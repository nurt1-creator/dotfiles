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
-- Плавающие окна с заданным размером и центрированием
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

-- Плавающие + по центру
hl.window_rule({
    match  = { class = "^(file_progress|dialog|download|notification|error|splash|confirmreset)$" },
    float  = true,
    center = true,
})

-- Плавающие без центрирования
hl.window_rule({
    match = { class = "^(org.kde.polkit-kde-authentication-agent-1|confirm)$" },
    float = true,
})

-- Прозрачность
hl.window_rule({ match = { class = "^(kitty)$" },   opacity = "0.80 0.65" })
hl.window_rule({ match = { class = "^(thunar)$" },  opacity = "0.85 0.70" })
hl.window_rule({ match = { class = "^(code)$" },    opacity = "0.85 0.70" })
hl.window_rule({ match = { class = "^(firefox)$" }, opacity = "0.90 0.75" })

-- Steam-игры
hl.window_rule({
    match      = { class = "^(steam_app).*" },
    fullscreen = true,
    workspace  = "5",
    monitor    = "1", -- у тебя один монитор (DP-2), так что это правило, скорее всего, ни на что не влияет
})

-- showmethekey
hl.window_rule({
    match       = { class = "^(showmethekey-gtk)$" },
    pin         = true,
    float       = true,
    border_size = 0,
    no_focus    = true,
})

-- Было: windowrulev2 = noborder 0, class:^()$
-- Ничего не делает (border_size и так 0 глобально), поэтому убрано.

-- Picture-in-Picture
hl.window_rule({
    match = { title = "^(Picture-in-Picture)$" },
    float = true,
    pin   = true,
    move  = { "monitor_w * 0.695", "monitor_h * 0.04" },
    size  = { "monitor_w * 0.3", "monitor_h * 0.3" },
})
