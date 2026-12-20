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
local mainMod = "SUPER" -- the "Windows" key
local terminal = "kitty"
local fileManager = "dolphin"
local menu = "$HOME/.config/rofi/launcher/app-launcher.sh"
local window = "$HOME/.config/rofi/launcher/window-launcher.sh"
local browser = "firefox"
local ide = "zeditor"

-- Apps and scripts
hl.bind(mainMod .. " + F", hl.dsp.exec_cmd(browser), { description = "Apps: Browser" })
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd(terminal), { description = "Apps: Terminal" })
hl.bind(mainMod .. " + Q", hl.dsp.window.close(), { description = "Windows: Close window" })
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.exit(), { description = "System: Exit Hyprland" })
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd(fileManager), { description = "Apps: File manager" })
hl.bind(mainMod .. " + W", hl.dsp.window.float({ action = "toggle" }), { description = "Windows: Toggle floating" })
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd(menu), { description = "Menus: App launcher" })
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"), { description = "Windows: Toggle split direction" })
hl.bind(mainMod .. " + BackSpace", hl.dsp.exec_cmd("$HOME/.config/rofi/powermenu/powermenu.sh"), { description = "Menus: Power menu" })
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/reload_bar.sh"), { description = "System: Restart the bar" })
hl.bind(mainMod .. " + S", hl.dsp.exec_cmd("$HOME/.config/rofi/screenshot/screenshot.sh"), { description = "Menus: Screenshot" })
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("$HOME/.config/rofi/mplayer/mplayer.sh"), { description = "Menus: Music controls" })
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("pidof hyprlock || hyprlock"), { description = "System: Lock screen" })
hl.bind(mainMod .. " + N", hl.dsp.exec_cmd("qs ipc call notifications toggle"), { description = "Menus: Notification center" })
hl.bind(mainMod .. " + V", hl.dsp.exec_cmd("$HOME/.config/rofi/clipboard/clipboard-launcher.sh"), { description = "Menus: Clipboard history" })
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd(ide), { description = "Apps: Code editor" })
hl.bind(mainMod .. " + I", hl.dsp.exec_cmd("qs ipc call wallpaper toggle"), { description = "Menus: Wallpaper picker" })
hl.bind(mainMod .. " + TAB", hl.dsp.exec_cmd(window), { description = "Menus: Window switcher" })
-- Switch keyboard layout; Quickshell shows the layout OSD
hl.bind(mainMod .. " + SPACE", hl.dsp.exec_cmd("hyprctl switchxkblayout all next"), { description = "System: Switch keyboard layout" })

-- Keybind cheatsheet (Quickshell). Every bind has a "Group: what it does"
-- description; the cheatsheet reads them from Hyprland.
hl.bind(mainMod .. " + slash", hl.dsp.exec_cmd("qs ipc call keybinds toggle"), { description = "System: Keybind cheatsheet" })

-- Focus
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }), { description = "Windows: Move focus" })
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }), { description = "Windows: Move focus" })
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }), { description = "Windows: Move focus" })
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }), { description = "Windows: Move focus" })

-- Workspaces 1-10 (workspace 10 uses the 0 key)
for i = 1, 10 do
	local key = tostring(i % 10)
	hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }), { description = "Workspaces: Go to workspace" })
	hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), { description = "Workspaces: Move window to workspace" })
	hl.bind(mainMod .. " + SHIFT + ALT + " .. key, hl.dsp.window.move({ workspace = i, follow = false }), { description = "Workspaces: Send to workspace (stay)" })
end

hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ workspace = "+1" }), { description = "Workspaces: Move window to next / previous" })
hl.bind(mainMod .. " + SHIFT + left", hl.dsp.window.move({ workspace = "-1" }), { description = "Workspaces: Move window to next / previous" })

hl.bind(mainMod .. " + SHIFT + ALT + right", hl.dsp.window.move({ workspace = "+1", follow = false }), { description = "Workspaces: Send to next / previous (stay)" })
hl.bind(mainMod .. " + SHIFT + ALT + left", hl.dsp.window.move({ workspace = "-1", follow = false }), { description = "Workspaces: Send to next / previous (stay)" })

hl.bind(mainMod .. " + ALT + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), { description = "Windows: Toggle fullscreen" })

-- Mouse wheel: switch workspaces
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Workspaces: Scroll through workspaces" })
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }), { description = "Workspaces: Scroll through workspaces" })

-- Move/resize windows with the mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Windows: Move window" })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Windows: Resize window" })

-- Volume, brightness (bindel -> locked + repeating)
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/volume.sh up"),
	{ locked = true, repeating = true, description = "Media: Volume up / down" }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/volume.sh down"),
	{ locked = true, repeating = true, description = "Media: Volume up / down" }
)
hl.bind(
	"XF86AudioMute",
	hl.dsp.exec_cmd("pactl set-sink-mute @DEFAULT_SINK@ toggle"),
	{ locked = true, repeating = true, description = "Media: Mute" }
)
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
	{ locked = true, repeating = true, description = "Media: Mute microphone" }
)
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true, description = "Media: Brightness up / down" })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true, description = "Media: Brightness up / down" })

-- Media keys (bindl -> locked)
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true, description = "Media: Next / previous track" })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Media: Play / pause" })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, description = "Media: Play / pause" })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true, description = "Media: Next / previous track" })
