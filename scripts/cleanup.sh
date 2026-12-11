#!/usr/bin/env bash

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m' # No Color, so the next line doesn't have the assigned color

echo "================================================="
echo "                 System Cleanup                  "
echo "================================================="

# Check for root privileges, $EUID -ne 0 stops the script from running without root permits
if [ "$EUID" -ne 0 ]; then
    echo -e "${RED}Error: This script needs to run with sudo to handle system maintenance.${NC}"
    exit 1
fi
REAL_USER=${SUDO_USER:-$USER}
REAL_HOME=$(getent passwd "$REAL_USER" | cut -d: -f6)

# Capture initial free disk space in KB
START_SPACE=$(df / | awk 'NR==2 {print $4}')

# ---------------------------------------------------------------------
# 1. Orphans cleaning
# ---------------------------------------------------------------------
echo -e "\n[1/6] Scanning for Orphan Packages (pacman -Qdt)..."

ORPHANS=$(pacman -Qdtq)

if [ -n "$ORPHANS" ]; then
    echo "Found orphan dependencies:"
    echo "$ORPHANS" | sed 's/^/  - /'
    read -p "Continue with the elimination of orphans? (y/N): " choice

    if [[ "$choice" =~ ^[Yy]$ ]]; then
        echo -e "${GREEN}Removing orphans...${NC}"
        pacman -Rns --noconfirm $ORPHANS
        echo -e "${GREEN}[DONE]${NC}"
    else
        echo "Skipping orphan removal"
    fi
else
    echo -e "${GREEN}No orphan packages found${NC}"
fi

# ---------------------------------------------------------------------
# 2. Cleaning the yay cache
# ---------------------------------------------------------------------
echo -e "\n[2/6] Scanning the disk for obsolete AUR packages (~/.cache/yay/)..."

YAY_CACHE="$REAL_HOME/.cache/yay"

if [ -d "$YAY_CACHE" ]; then
    YAY_SIZE=$(du -sh "$YAY_CACHE" 2>/dev/null | cut -f1)
    echo -e "Yay Cache found: ${RED}${YAY_SIZE}${NC}"
    read -p "Continue with the cache cleaning? (y/N): " choice

    if [[ "$choice" =~ ^[Yy]$ ]]; then
        echo -e "${GREEN}Removing cache...${NC}"
        runuser -u "$REAL_USER" -- yay -Sc --noconfirm # NEVER run yay with root permits

        YAY_AFTER=$(du -sh "$YAY_CACHE" 2>/dev/null | cut -f1)
        echo -e "${GREEN}[DONE]${NC} Disk space after cleaning: ${YAY_AFTER}"
    else
        echo "Skipping cache cleaning"
    fi
else
    echo -e "${GREEN}No cache found.${NC}"
fi

# ---------------------------------------------------------------------
# 3. Explicit packages
# ---------------------------------------------------------------------
echo -e "\n[3/6] Checking for specific redundant software blocks..."

# Function to safely check and offer package block removal
check_and_remove_block() {
    local block_name="$1"
    local description="$2"
    shift 2
    local pkgs_to_check=("$@")
    local found_pkgs=()

    for pkg in "${pkgs_to_check[@]}"; do
        if pacman -Qq "$pkg" &>/dev/null; then
            found_pkgs+=("$pkg")
        fi
    done

    if [ ${#found_pkgs[@]} -gt 0 ]; then
        echo -e "\nFound ${block_name} Packages:"
        for p in "${found_pkgs[@]}"; do echo "  - $p"; done
        echo -e "${description}"

        echo -e "  If you choose YES (y): The command 'pacman -Rns' will explicitly strip out"
        echo -e "  this pre-defined structural group of applications, freeing up system storage."
        echo -e "  If you choose NO (n): This software block will remain completely untouched."
        read -p "Remove this entire block? (y/N): " choice
        if [[ "$choice" =~ ^[Yy]$ ]]; then
            echo -e "${GREEN}Removing ${block_name} stack...${NC}"
            pacman -Rns --noconfirm "${found_pkgs[@]}"
        else
            echo "Keeping ${block_name} stack."
        fi
    fi
}

# Scan individual structural blocks
check_and_remove_block "Remote Desktop / VM Integration" \
    "  Provides XRDP server environments and Hyper-V guest interactions. Safe to remove if you don't remote into this desktop via RDP." \
    xrdp xorgxrdp pipewire-module-xrdp-git hyperv

check_and_remove_block "Leftover Development Tools" \
    "  Compilers and modules (like LDC/D-lang and extra CMake extensions) that are typically only needed for custom builds." \
    ldc gtkd extra-cmake-modules

check_and_remove_block "Redundant Mirroring Utilities" \
    "  Standard Arch Reflector setup. Safe to drop since you use cachyos-rate-mirrors." \
    reflector

# Dynamic Network & Sharing breakdown
NETWORK_TARGETS=(samba gvfs-smb gvfs-dnssd arp-scan tcpdump wireshark-cli nmap)
FOUND_NET=()

for pkg in "${NETWORK_TARGETS[@]}"; do
    if pacman -Qq "$pkg" &>/dev/null; then
        FOUND_NET+=("$pkg")
    fi
done

if [ ${#FOUND_NET[@]} -gt 0 ]; then
    echo -e "\nFound Network & Sharing Services Packages:"
    for p in "${FOUND_NET[@]}"; do
        # Dynamically query local descriptions and trim extra formatting spaces
        PKG_DESC=$(pacman -Qi "$p" 2>/dev/null | grep -E "^Description" | cut -d':' -f2- | xargs)
        echo -e "  - ${GREEN}$p${NC} : $PKG_DESC"
    done
    read -p "Remove this entire block? (y/N): " choice
    if [[ "$choice" =~ ^[Yy]$ ]]; then
        echo -e "${GREEN}Removing Network & Sharing Services stack...${NC}"
        pacman -Rns --noconfirm "${FOUND_NET[@]}"
    else
        echo "Keeping Network & Sharing Services stack."
    fi
fi

# ---------------------------------------------------------------------
# 4. System timers
# ---------------------------------------------------------------------
echo -e "\n[4/6] Auditing Dead Systemd Timers..."

if systemctl list-timers --all | grep -q "reflector.timer"; then
    echo -e "Found lingering reflector.timer (package was previously removed)."
    echo -e "\nThe main package was uninstalled, but its systemd automation timer is still checking"
    echo -e "  in the background, triggering useless system log failures."

    read -p "Disable and stop this dead timer? (y/N): " choice
    if [[ "$choice" =~ ^[Yy]$ ]]; then
        echo -e "${GREEN}Disabling reflector.timer...${NC}"
        systemctl disable --now reflector.timer
        systemctl daemon-reload
    fi
else
    echo -e "${GREEN}No dangling reflector timers active.${NC}"
fi

# ---------------------------------------------------------------------
# 5. Pacman cache cleaning
# ---------------------------------------------------------------------
echo -e "\n[5/6] Cleaning Pacman Package Cache..."

if command -v paccache &>/dev/null; then
    CURRENT_CACHE=$(du -sh /var/cache/pacman/pkg/ | cut -f1)
    echo -e "Current Pacman Cache Size: $CURRENT_CACHE"
    read -p "Trim cache down to last 2 versions? (y/N): " choice

    if [[ "$choice" =~ ^[Yy]$ ]]; then
        echo "Running paccache (keeping last 2 versions)..."
        paccache -rk2
        echo -e "\nRemoving cached files for uninstalled packages..."
        paccache -ruk0
        echo -e "${GREEN}[DONE]${NC}"
    fi
else
    echo -e "${RED}paccache utility (pacman-contrib) not found. Skipping.${NC}"
fi

# ---------------------------------------------------------------------
# 6. Systemd Journal cleaning
# ---------------------------------------------------------------------
echo -e "\n[6/6] Checking Systemd Journal Log Size..."

CURRENT_LOGS=$(journalctl --disk-usage | grep -oE '[0-9.]+[KMGT]' || echo "0B")

echo -e "Current System Logs Size: $CURRENT_LOGS"
echo -e "\nSystemd constantly logs kernel operations and errors, growing relentlessly over months of uptime."

echo ""
read -p "Vacuum logs down to a max of 200MB? (y/N): " choice
if [[ "$choice" =~ ^[Yy]$ ]]; then
    echo -e "${GREEN}Vacuuming logs...${NC}"
    journalctl --vacuum-size=200M
fi

# ---------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------
END_SPACE=$(df / | awk 'NR==2 {print $4}')
SPARED_KB=$((END_SPACE - START_SPACE))

echo -e "\n${GREEN}Maintenance Script Executed Successfully  ${NC}"

# Display spared disk space summary at the bottom
if [ "$SPARED_KB" -gt 0 ]; then
    if [ "$SPARED_KB" -ge 1048576 ]; then
        SPARED_HUMAN=$(awk "BEGIN {printf \"%.2f GB\", $SPARED_KB/1048576}")
    else
        SPARED_HUMAN=$(awk "BEGIN {printf \"%.2f MB\", $SPARED_KB/1024}")
    fi
    echo -e "${YELLOW}         Total Disk Space Recovered: $SPARED_HUMAN${NC}"
else
    echo -e "${GREEN}         No disk space was modified during this run.${NC}"
fi


