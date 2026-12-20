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
hl.env("XCURSOR_THEME", "Fuchsia")

hl.env("QT_QPA_PLATFORM", "wayland")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")  -- Qt colors from matugen (~/.config/qt6ct)
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", "1")

hl.env("GDK_BACKEND", "wayland,x11")
-- GTK theme is set with gsettings (adw-gtk3-dark), colors in gtk-3.0/gtk-4.0 gtk.css

hl.env("SDL_VIDEODRIVER", "wayland")
hl.env("CLUTTER_BACKEND", "wayland")

hl.env("MOZ_ENABLE_WAYLAND", "1")

hl.env("ELECTRON_OZONE_PLATFORM_HINT", "wayland")
