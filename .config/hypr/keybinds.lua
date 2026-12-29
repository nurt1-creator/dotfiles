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

-- Custom combos set from the keybind cheatsheet (Super + /) live in
-- keybinds-overrides.lua as { ["Group: description"] = "SUPER + SHIFT + B" }.
-- bind() uses the custom combo when there is one; if it is invalid, the
-- default combo below is used, so a bad override never breaks the config.
local ok, overrides = pcall(require, "keybinds-overrides")
if not ok or type(overrides) ~= "table" then overrides = {} end

local function bind(combo, action, opts)
	local custom = opts and opts.description and overrides[opts.description]
	if custom and custom ~= combo then
		-- hl.bind returns nil when it cannot create the bind (e.g. unknown key)
		local okBind, created = pcall(hl.bind, custom, action, opts)
		if okBind and created then return end
	end
	hl.bind(combo, action, opts)
end

-- Apps and scripts
bind(mainMod .. " + F", hl.dsp.exec_cmd(browser), { description = "Apps: Browser" })
bind(mainMod .. " + T", hl.dsp.exec_cmd(terminal), { description = "Apps: Terminal" })
bind(mainMod .. " + Q", hl.dsp.window.close(), { description = "Windows: Close window" })
bind(mainMod .. " + SHIFT + H", hl.dsp.exit(), { description = "System: Exit Hyprland" })
bind(mainMod .. " + D", hl.dsp.exec_cmd(fileManager), { description = "Apps: File manager" })
bind(mainMod .. " + W", hl.dsp.window.float({ action = "toggle" }), { description = "Windows: Toggle floating" })
bind(mainMod .. " + A", hl.dsp.exec_cmd(menu), { description = "Menus: App launcher" })
bind(mainMod .. " + J", hl.dsp.layout("togglesplit"), { description = "Windows: Toggle split direction" })
bind(mainMod .. " + BackSpace", hl.dsp.exec_cmd("$HOME/.config/rofi/powermenu/powermenu.sh"), { description = "Menus: Power menu" })
bind(mainMod .. " + SHIFT + W", hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/reload_bar.sh"), { description = "System: Restart the bar" })
bind(mainMod .. " + S", hl.dsp.exec_cmd("$HOME/.config/rofi/screenshot/screenshot.sh"), { description = "Menus: Screenshot" })
bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/ocr.sh"), { description = "System: Copy text from the screen" })
bind(mainMod .. " + R", hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/record.sh screen"), { description = "System: Record the screen (start / stop)" })
bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/record.sh area"), { description = "System: Record an area (start / stop)" })
bind(mainMod .. " + period", hl.dsp.exec_cmd("$HOME/.config/rofi/emoji/emoji.sh"), { description = "Menus: Emoji and symbols" })
bind(mainMod .. " + SHIFT + C", hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/color-pick.sh"), { description = "System: Pick a color from the screen" })
bind(mainMod .. " + U", hl.dsp.exec_cmd("$HOME/.config/rofi/updates/updates.sh"), { description = "Menus: System updates" })
bind(mainMod .. " + M", hl.dsp.exec_cmd("qs ipc call music toggle"), { description = "Menus: Music player" })
bind(mainMod .. " + G", hl.dsp.exec_cmd("qs ipc call spotify toggle"), { description = "Apps: Spotify" })
bind(mainMod .. " + L", hl.dsp.exec_cmd("pidof hyprlock || hyprlock"), { description = "System: Lock screen" })
bind(mainMod .. " + N", hl.dsp.exec_cmd("qs ipc call notifications toggle"), { description = "Menus: Notification center" })
bind(mainMod .. " + V", hl.dsp.exec_cmd("$HOME/.config/rofi/clipboard/clipboard-launcher.sh"), { description = "Menus: Clipboard history" })
bind(mainMod .. " + C", hl.dsp.exec_cmd(ide), { description = "Apps: Code editor" })
bind(mainMod .. " + P", hl.dsp.exec_cmd("qs ipc call quicksettings toggle"), { description = "Menus: Quick settings" })
bind(mainMod .. " + I", hl.dsp.exec_cmd("qs ipc call wallpaper toggle"), { description = "Menus: Wallpaper picker" })
bind(mainMod .. " + TAB", hl.dsp.exec_cmd(window), { description = "Menus: Window switcher" })
-- Switch keyboard layout; Quickshell shows the layout OSD. Works on the lock screen too (locked)
bind(mainMod .. " + SPACE", hl.dsp.exec_cmd("hyprctl switchxkblayout all next"), { locked = true, description = "System: Switch keyboard layout" })

-- Keybind cheatsheet (Quickshell). Every bind has a "Group: what it does"
-- description; the cheatsheet reads them from Hyprland.
bind(mainMod .. " + slash", hl.dsp.exec_cmd("qs ipc call keybinds toggle"), { description = "System: Keybind cheatsheet" })

-- Focus
bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }), { description = "Windows: Move focus" })
bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }), { description = "Windows: Move focus" })
bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }), { description = "Windows: Move focus" })
bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }), { description = "Windows: Move focus" })

-- Workspaces 1-10 (workspace 10 uses the 0 key)
for i = 1, 10 do
	local key = tostring(i % 10)
	bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }), { description = "Workspaces: Go to workspace" })
	bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), { description = "Workspaces: Move window to workspace" })
	bind(mainMod .. " + SHIFT + ALT + " .. key, hl.dsp.window.move({ workspace = i, follow = false }), { description = "Workspaces: Send to workspace (stay)" })
end

bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ workspace = "+1" }), { description = "Workspaces: Move window to next / previous" })
bind(mainMod .. " + SHIFT + left", hl.dsp.window.move({ workspace = "-1" }), { description = "Workspaces: Move window to next / previous" })

bind(mainMod .. " + SHIFT + ALT + right", hl.dsp.window.move({ workspace = "+1", follow = false }), { description = "Workspaces: Send to next / previous (stay)" })
bind(mainMod .. " + SHIFT + ALT + left", hl.dsp.window.move({ workspace = "-1", follow = false }), { description = "Workspaces: Send to next / previous (stay)" })

bind(mainMod .. " + ALT + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), { description = "Windows: Toggle fullscreen" })

-- Mouse wheel: switch workspaces
bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { description = "Workspaces: Scroll through workspaces" })
bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }), { description = "Workspaces: Scroll through workspaces" })

-- Move/resize windows with the mouse
bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true, description = "Windows: Move window" })
bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, description = "Windows: Resize window" })

-- Volume, brightness (bindel -> locked + repeating)
bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/volume.sh up"),
	{ locked = true, repeating = true, description = "Media: Volume up / down" }
)
bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/volume.sh down"),
	{ locked = true, repeating = true, description = "Media: Volume up / down" }
)
bind(
	"XF86AudioMute",
	hl.dsp.exec_cmd("pactl set-sink-mute @DEFAULT_SINK@ toggle"),
	{ locked = true, repeating = true, description = "Media: Mute" }
)
bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),
	{ locked = true, repeating = true, description = "Media: Mute microphone" }
)
bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"), { locked = true, repeating = true, description = "Media: Brightness up / down" })
bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true, description = "Media: Brightness up / down" })

-- Media keys (bindl -> locked)
bind("XF86AudioNext", hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/media.sh next"), { locked = true, description = "Media: Next / previous track" })
bind("XF86AudioPause", hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/media.sh play-pause"), { locked = true, description = "Media: Play / pause" })
bind("XF86AudioPlay", hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/media.sh play-pause"), { locked = true, description = "Media: Play / pause" })
bind("XF86AudioPrev", hl.dsp.exec_cmd("$HOME/.config/hypr/Scripts/media.sh previous"), { locked = true, description = "Media: Next / previous track" })
