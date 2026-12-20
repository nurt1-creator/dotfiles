--     /$$   /$$                     /$$       /$$                 /$$
--    | $$  /$$/                    | $$      |__/                | $$
--    | $$ /$$/   /$$$$$$  /$$   /$$| $$$$$$$  /$$ /$$$$$$$   /$$$$$$$  /$$$$$$$
--    | $$$$$/   /$$__  $$| $$  | $$| $$__  $$| $$| $$__  $$ /$$__  $$ /$$_____/
--    | $$  $$  | $$$$$$$$| $$  | $$| $$  \ $$| $$| $$  \ $$| $$  | $$|  $$$$$$
--    | $$\  $$ | $$_____/| $$  | $$| $$  | $$| $$| $$  | $$| $$  | $$ \____  $$
--    | $$ \  $$|  $$$$$$$|  $$$$$$$| $$$$$$$/| $$| $$  | $$|  $$$$$$$ /$$$$$$$/
--    |__/  \__/ \_______/ \____  $$|_______/ |__/|__/  |__/ \_______/|_______/
--                         /$$  | $$
--                        |  $$$$$$/
--                         \______/
local mainMod = "SUPER" -- клавиша "Windows"
local terminal = "kitty"
local fileManager = "dolphin"
local menu = "$HOME/.config/rofi/launcher/app-launcher.sh"
local window = "$HOME/.config/rofi/launcher/window-launcher.sh"
local browser = "firefox"
local ide = "zeditor"

-- Приложения и скрипты
hl.bind(mainMod .. " + F", hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.exit())
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + W", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd(menu))
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + BackSpace", hl.dsp.exec_cmd("$HOME/.config/rofi/powermenu/powermenu.sh"))
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/reload_bar.sh"))
hl.bind(mainMod .. " + S", hl.dsp.exec_cmd("$HOME/.config/rofi/screenshot/screenshot.sh"))
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("$HOME/.config/rofi/mplayer/mplayer.sh"))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("swaylock"))
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("swaync-client -t"))
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("$HOME/.config/rofi/clipboard/clipboard-launcher.sh"))
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd(ide))
hl.bind(mainMod .. " + I", hl.dsp.exec_cmd("$HOME/.config/rofi/wallselect/wallselect.sh"))
hl.bind(mainMod .. " + TAB", hl.dsp.exec_cmd(window))
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd("~/.config/hypr/Scripts/layout.sh"))

-- Фокус
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))

-- Воркспейсы 1-6 (чтобы вернуть 7-10, поставь верхнюю границу 10; для 10 нужна клавиша 0)
for i = 1, 6 do
	local key = tostring(i)
	hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
	hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
	hl.bind(mainMod .. " + SHIFT + ALT + " .. key, hl.dsp.window.move({ workspace = i, follow = false }))
end

hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ workspace = "+1" }))
hl.bind(mainMod .. " + SHIFT + left", hl.dsp.window.move({ workspace = "-1" }))

hl.bind(mainMod .. " + SHIFT + ALT + right", hl.dsp.window.move({ workspace = "+1", follow = false }))
hl.bind(mainMod .. " + SHIFT + ALT + left", hl.dsp.window.move({ workspace = "-1", follow = false }))

hl.bind(mainMod .. " + ALT + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }))

-- Колесо мыши: переключение воркспейсов
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Перетаскивание/ресайз окон мышью
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Громкость, яркость (bindel -> locked + repeating)
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/volume.sh up"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/volume.sh down"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioMute",
	hl.dsp.exec_cmd("pactl set-sink-mute @DEFAULT_SINK@ toggle"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
	{ locked = true, repeating = true }
)
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })

-- Медиа-клавиши (bindl -> locked)
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })
