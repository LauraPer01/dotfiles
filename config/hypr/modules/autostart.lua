
---- AUTOSTART ----

-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:

local startup = { "hypridle" }
hl.on("hyprland.start", function()
    for i = 1, #startup do
        hl.exec_cmd(startup[i])
    end
end)

-- Start noctalia
hl.on("hyprland.start", function()
  hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
  hl.exec_cmd("systemctl --user start hyprpolkitagent")
  hl.exec_cmd("noctalia --daemon")
  hl.exec_cmd("noctalia msg clipboard-clear") 
end)

-- Start pluggins
hl.on("hyprland.start", function()
  hl.exec_cmd("hyprpm reload -n") -- reloads pluggins
  hl.exec_cmd("source ~/.zshrc") -- reloads the shell
end)

-- Autostart apps
hl.on("hyprland.start", function()
    hl.exec_cmd("firefox")
end)


