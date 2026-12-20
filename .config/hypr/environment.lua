--     /$$$$$$$$                      /$$                                                         /$$
--    | $$_____/                     |__/                                                        | $$
--    | $$       /$$$$$$$  /$$    /$$ /$$  /$$$$$$   /$$$$$$  /$$$$$$/$$$$   /$$$$$$  /$$$$$$$  /$$$$$$
--    | $$$$$   | $$__  $$|  $$  /$$/| $$ /$$__  $$ /$$__  $$| $$_  $$_  $$ /$$__  $$| $$__  $$|_  $$_/
--    | $$__/   | $$  \ $$ \  $$/$$/ | $$| $$  \__/| $$  \ $$| $$ \ $$ \ $$| $$$$$$$$| $$  \ $$  | $$
--    | $$      | $$  | $$  \  $$$/  | $$| $$      | $$  | $$| $$ | $$ | $$| $$_____/| $$  | $$  | $$ /$$
--    | $$$$$$$$| $$  | $$   \  $/   | $$| $$      |  $$$$$$/| $$ | $$ | $$|  $$$$$$$| $$  | $$  |  $$$$/
--    |________/|__/  |__/    \_/    |__/|__/       \______/ |__/ |__/ |__/ \_______/|__/  |__/   \___/
--
--
--
hl.env("XCURSOR_SIZE", "24")
hl.env("XCURSOR_THEME", "OutLier")

hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("QT_QPA_PLATFORMTHEME", "qt5ct")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")

hl.env("GDK_BACKEND", "wayland,x11")
hl.env("GTK_THEME", "Adwaita:dark")

hl.env("SDL_VIDEODRIVER", "wayland")
hl.env("CLUTTER_BACKEND", "wayland")

hl.env("MOZ_ENABLE_WAYLAND", "1")

hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")
