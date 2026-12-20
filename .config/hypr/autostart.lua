--      /$$$$$$              /$$                           /$$                           /$$
--     /$$__  $$            | $$                          | $$                          | $$
--    | $$  \ $$ /$$   /$$ /$$$$$$    /$$$$$$   /$$$$$$$ /$$$$$$    /$$$$$$   /$$$$$$  /$$$$$$
--    | $$$$$$$$| $$  | $$|_  $$_/   /$$__  $$ /$$_____/|_  $$_/   |____  $$ /$$__  $$|_  $$_/
--    | $$__  $$| $$  | $$  | $$    | $$  \ $$|  $$$$$$   | $$      /$$$$$$$| $$  \__/  | $$
--    | $$  | $$| $$  | $$  | $$ /$$| $$  | $$ \____  $$  | $$ /$$ /$$__  $$| $$        | $$ /$$
--    | $$  | $$|  $$$$$$/  |  $$$$/|  $$$$$$/ /$$$$$$$/  |  $$$$/|  $$$$$$$| $$        |  $$$$/
--    |__/  |__/ \______/    \___/   \______/ |_______/    \___/   \_______/|__/         \___/
--
--
--
hl.on("hyprland.start", function()
    hl.exec_cmd("/usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1")
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("swaync -s $HOME/.config/swaync/style.css")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("qs -d")  -- бар на Quickshell
    -- Обои + цветовая тема: восстанавливает последние выбранные обои
    hl.exec_cmd("$HOME/.config/hypr/Scripts/set-wall.sh")
    hl.exec_cmd("systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("/usr/lib/xdg-desktop-portal-hyprland")
    hl.exec_cmd("xdg-desktop-portal")
end)
