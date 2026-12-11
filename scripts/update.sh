#!/usr/bin/env bash

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;36m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "=================================================="
echo -e "               System Update Manager              "
echo -e "=================================================="
echo -e "Checking for updates..."

if [ "$EUID" -eq 0 ]; then
    echo -e "${RED}Error: NEVER execute yay and sudo at the same time${NC}"
    exit 1
fi

UPDATES_OF=$(checkupdates 2>/dev/null)
UPDATES_AUR=$(yay -Qua 2>/dev/null)

UPDATES_COUNT_OF=$([ -n "$UPDATES_OF" ] && echo "$UPDATES_OF" | wc -l || echo 0)
UPDATES_COUNT_AUR=$([ -n "$UPDATES_AUR" ] && echo "$UPDATES_AUR" | wc -l || echo 0)

TOTAL_UPDATES=$((UPDATES_COUNT_OF + UPDATES_COUNT_AUR))

if [ "$TOTAL_UPDATES" -gt 0 ]; then
    echo -e "\n${YELLOW}Found${UPDATES_COUNT_OF} official updates and ${UPDATES_COUNT_AUR} AUR updates.${NC}"

    if [ "$UPDATES_COUNT_OF" -gt 0 ]; then
        echo -e "\n${BLUE}~~~~~ Official Packages ~~~~~${NC}"
        echo "$UPDATES_OF"
    fi

    if [ "$UPDATES_COUNT_AUR" -gt 0 ]; then
        echo -e "\n${BLUE}~~~~~ AUR Packages ~~~~~${NC}"
        echo "$UPDATES_AUR"
    fi

    echo ""

    read -p "Would you like to update the system (yay -Syu)? (y/N): " choice
    
    if [[ "$choice" =~ ^[Yy]$ ]]; then
        echo -e "${GREEN}Updating the system...${NC}"
        yay -Syu
    else
        echo -e "Skipping system update."
    fi
else 
    echo -e "\n${YELLOW}No updates available.${NC}"
fi


