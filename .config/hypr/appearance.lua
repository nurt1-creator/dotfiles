--      /$$$$$$
--     /$$__  $$
--    | $$  \ $$  /$$$$$$   /$$$$$$   /$$$$$$   /$$$$$$   /$$$$$$  /$$$$$$  /$$$$$$$   /$$$$$$$  /$$$$$$
--    | $$$$$$$$ /$$__  $$ /$$__  $$ /$$__  $$ |____  $$ /$$__  $$|____  $$| $$__  $$ /$$_____/ /$$__  $$
--    | $$__  $$| $$  \ $$| $$  \ $$| $$$$$$$$  /$$$$$$$| $$  \__/ /$$$$$$$| $$  \ $$| $$      | $$$$$$$$
--    | $$  | $$| $$  | $$| $$  | $$| $$_____/ /$$__  $$| $$      /$$__  $$| $$  | $$| $$      | $$_____/
--    | $$  | $$| $$$$$$$/| $$$$$$$/|  $$$$$$$|  $$$$$$$| $$     |  $$$$$$$| $$  | $$|  $$$$$$$|  $$$$$$$
--    |__/  |__/| $$____/ | $$____/  \_______/ \_______/|__/      \_______/|__/  |__/ \_______/ \_______/
--              | $$      | $$
--              | $$      | $$
--              |__/      |__/
-- Цвета рамок из обоев (файл генерирует matugen; если его ещё нет — пропускаем)
pcall(require, "colors")

-- Layer rules (бывшие layerrule + blurls из windowrules.conf)
hl.layer_rule({
    match        = { namespace = "quickshell-bar" },
    blur         = true,
    ignore_alpha = 0.2,
})

hl.config({
    general = {
        gaps_in     = 7,
        gaps_out    = 10,
        border_size = 2,

        layout = "dwindle",

        allow_tearing         = false,
        resize_on_border      = false,
        extend_border_grab_area = 15,
        hover_icon_on_border  = true,
    },

    decoration = {
        rounding = 8,

        blur = {
            enabled           = true,
            size              = 7,
            passes            = 3,
            new_optimizations = true,
            xray              = true,
            ignore_opacity    = true,
            noise             = 0.02,
            contrast          = 1.5,
        },

        active_opacity     = 0.9,
        inactive_opacity   = 0.8,
        fullscreen_opacity = 1.0, -- было 2 (допустимый диапазон 0..1)

        dim_inactive = false,
        dim_strength = 0.5,
        dim_special  = 0.2,
        dim_around   = 0.4,
    },

    animations = {
        enabled = true,
    },
})

-- Кривые
hl.curve("myBezier", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })
hl.curve("linear",   { type = "bezier", points = { { 0.0, 0.0 },  { 1.0, 1.0 } } })
hl.curve("wind",     { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.0 } } })
hl.curve("winIn",    { type = "bezier", points = { { 0.1, 1.1 },  { 0.1, 1.0 } } })
hl.curve("winOut",   { type = "bezier", points = { { 0.3, -0.3 }, { 0.0, 1.0 } } })

-- Анимации
hl.animation({ leaf = "windows",    enabled = true, speed = 4, bezier = "wind",   style = "slide" })
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 4, bezier = "winIn",  style = "slide" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 4, bezier = "winOut", style = "slide" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 4, bezier = "wind",  style = "slide" })

hl.animation({ leaf = "border",      enabled = true, speed = 3, bezier = "linear" })
hl.animation({ leaf = "borderangle", enabled = true, speed = 8, bezier = "linear", style = "loop" })

hl.animation({ leaf = "fade",    enabled = true, speed = 4, bezier = "wind" })
hl.animation({ leaf = "fadeIn",  enabled = true, speed = 4, bezier = "winIn" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 4, bezier = "winOut" })

hl.animation({ leaf = "workspaces",       enabled = true, speed = 4, bezier = "wind", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3, bezier = "wind", style = "slidevert" })
