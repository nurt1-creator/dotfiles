--     /$$      /$$ /$$                 /$$                                             /$$
--    | $$  /$ | $$|__/                | $$                                            | $$
--    | $$ /$$$| $$ /$$ /$$$$$$$   /$$$$$$$  /$$$$$$  /$$  /$$  /$$  /$$$$$$  /$$   /$$| $$  /$$$$$$   /$$$$$$$
--    | $$/$$ $$ $$| $$| $$__  $$ /$$__  $$ /$$__  $$| $$ | $$ | $$ /$$__  $$| $$  | $$| $$ /$$__  $$ /$$_____/
--    | $$$$_  $$$$| $$| $$  \ $$| $$  | $$| $$  \ $$| $$ | $$ | $$| $$  \__/| $$  | $$| $$| $$$$$$$$|  $$$$$$
--    | $$$/ \  $$$| $$| $$  | $$| $$  | $$| $$  | $$| $$ | $$ | $$| $$      | $$  | $$| $$| $$_____/ \____  $$
--    | $$/   \  $$| $$| $$  | $$|  $$$$$$$|  $$$$$$/|  $$$$$/$$$$/| $$      |  $$$$$$/| $$|  $$$$$$$ /$$$$$$$/
--    |__/     \__/|__/|__/  |__/ \_______/ \______/  \_____/\___/ |__/       \______/ |__/ \_______/|_______/
--
--
--
-- Floating windows with a fixed size, centered
hl.window_rule({
    match  = { class = "^(pavucontrol)$" },
    float  = true,
    size   = "800 600",
    center = true,
})
hl.window_rule({
    match  = { class = "^(nm-connection-editor)$" },
    float  = true,
    size   = "600 400",
    center = true,
})
hl.window_rule({
    match  = { class = "^(blueman-manager)$" },
    float  = true,
    size   = "500 400",
    center = true,
})

-- Spotify window (Quickshell, Super+G)
hl.window_rule({
    match  = { class = "^(org.quickshell)$", title = "^(Spotify)$" },
    float  = true,
    size   = "1040 680",
    center = true,
})

-- Update terminal opened by the update menu (Super+U)
hl.window_rule({
    match  = { class = "^(updates)$" },
    float  = true,
    size   = "1000 650",
    center = true,
})

-- Floating + centered
hl.window_rule({
    match  = { class = "^(file_progress|dialog|download|notification|error|splash|confirmreset)$" },
    float  = true,
    center = true,
})

-- Floating, not centered
hl.window_rule({
    match = { class = "^(org.kde.polkit-kde-authentication-agent-1|confirm)$" },
    float = true,
})

-- Opacity
hl.window_rule({ match = { class = "^(kitty)$" },   opacity = "0.80 0.65" })
hl.window_rule({ match = { class = "^(thunar)$" },  opacity = "0.85 0.70" })
hl.window_rule({ match = { class = "^(code)$" },    opacity = "0.85 0.70" })
hl.window_rule({ match = { class = "^(firefox)$" }, opacity = "0.90 0.75" })

-- Steam games
hl.window_rule({
    match      = { class = "^(steam_app).*" },
    fullscreen = true,
    workspace  = "5",
    monitor    = "1", -- only one monitor (DP-2), so this rule most likely has no effect
})

-- showmethekey
hl.window_rule({
    match       = { class = "^(showmethekey-gtk)$" },
    pin         = true,
    float       = true,
    border_size = 0,
    no_focus    = true,
})

-- Removed: windowrulev2 = noborder 0, class:^()$ (it had no effect)

-- Picture-in-Picture
hl.window_rule({
    match = { title = "^(Picture-in-Picture)$" },
    float = true,
    pin   = true,
    move  = { "monitor_w * 0.695", "monitor_h * 0.04" },
    size  = { "monitor_w * 0.3", "monitor_h * 0.3" },
})
