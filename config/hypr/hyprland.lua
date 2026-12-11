
require("modules.binds")
require("modules.input")
require("modules.env")
require("modules.autostart")
require("modules.windows")
require("modules.misc")
require("modules.layout")
require("modules.looknfeel")
require("modules.monitors")
require("modules.plugins")
require("hyprland-gui")

hl.config({
    xwayland = {
        force_zero_scaling = true,
    }
})

hl.config({
    -- Keep monitor at scale 1.0 (or leave xwayland force_zero_scaling on)
    monitor = {
        "eDP-1, preferred, auto, 1",
    },
    env = {
        "GDK_SCALE,1",
        "QT_SCALE_FACTOR,1",
    },
})


--- PERMISSIONS ---

-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Permissions/
-- Please note permission changes here require a Hyprland restart and are not applied on-the-fly
-- for security reasons

hl.config({
  ecosystem = {
    enforce_permissions = true,
  },
})

hl.permission("^/usr/bin/noctalia$", "screencopy", "allow")
hl.permission("^hl-virtual-keyboard-noctalia$", "keyboard", "allow")
hl.permission("/usr/(bin|local/bin)/grim", "screencopy", "allow")
hl.permission("/usr/(lib|libexec|lib64)/xdg-desktop-portal-hyprland", "screencopy", "allow")
hl.permission("/usr/(bin|local/bin)/hyprpm", "plugin", "allow")