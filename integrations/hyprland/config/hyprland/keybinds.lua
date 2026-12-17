local vars = require("variables")
local fn = require("hyprland.functions")

-- Launcher
hl.bind("SUPER + SUPER_L", hl.dsp.exec_cmd("qs ipc -c apriell call launcher toggle"), { release = true })

hl.bind("SUPER + SHIFT + W", hl.dsp.exec_cmd("qs ipc -c apriell call wallpaper toggle"))
hl.bind("SUPER + L", hl.dsp.exec_cmd("qs ipc -c apriell call lock lock"))

-- Misc
hl.bind("SUPER + CTRL + ALT + Delete", hl.dsp.exec_cmd("hyprctl dispatch exit"))
-- Macro
hl.bind(vars.kbToggleMacro, hl.dsp.exec_cmd("/home/wreana/Documents/Personal/Project/bin/select-macro.sh"))
hl.bind(
	vars.kbStartMacro,
	hl.dsp.exec_cmd("/home/wreana/Documents/Personal/Project/bin/run-selected-macro.sh"),
	{ non_consuming = true, dont_inhibit = true }
)
hl.bind(
	vars.kbShiftStartMacro,
	hl.dsp.exec_cmd("/home/wreana/Documents/Personal/Project/bin/run-selected-macro.sh"),
	{ non_consuming = true, dont_inhibit = true }
)

-- Dynamic macro keybinds from config
local macro_keybinds_ok, macro_keybinds = pcall(require, "macro-keybinds")
if macro_keybinds_ok and type(macro_keybinds) == "table" then
	for _, entry in ipairs(macro_keybinds) do
		hl.bind(
			entry.keybind,
			hl.dsp.exec_cmd("/home/wreana/Documents/Personal/Project/bin/run-selected-macro.sh " .. entry.macro),
			{ non_consuming = true, dont_inhibit = true }
		)
	end
end
hl.bind(
	vars.kbBadhealt,
	hl.dsp.exec_cmd("/home/wreana/Documents/Personal/Project/bin/bad-health-swap.sh"),
	{ non_consuming = true, dont_inhibit = true }
)
hl.bind(
	vars.kbShiftBadhealt,
	hl.dsp.exec_cmd("/home/wreana/Documents/Personal/Project/bin/bad-health-swap.sh x"),
	{ non_consuming = true, dont_inhibit = true }
)

-- Brightness
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl --device intel_backlight set 5%+"), { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl --device intel_backlight set 5%-"), { locked = true, repeating = true })

for i = 1, 10 do
	local key = i % 10 -- 10 maps to key 0
	hl.bind(vars.kbGoToWs .. " + " .. key, fn.wsaction("focus", "", i))
	hl.bind(vars.kbMoveWinToWs .. " + " .. key, fn.wsaction("move", "", i))
	hl.bind(vars.kbGoToWsGroup .. " + " .. key, fn.wsaction("focus", "group", i))
	hl.bind(vars.kbMoveWinToWsGroup .. " + " .. key, fn.wsaction("move", "group", i))
end

-- Go to workspace -1/+1
hl.bind("SUPER + mouse_down", hl.dsp.focus({ workspace = "-1" }))
hl.bind("SUPER + mouse_up", hl.dsp.focus({ workspace = "+1" }))
hl.bind(vars.kbPrevWs, hl.dsp.focus({ workspace = "-1" }), { repeating = true })
hl.bind(vars.kbNextWs, hl.dsp.focus({ workspace = "+1" }), { repeating = true })
hl.bind("SUPER + Page_Up", hl.dsp.focus({ workspace = "-1" }), { repeating = true })
hl.bind("SUPER + Page_down", hl.dsp.focus({ workspace = "+1" }), { repeating = true })

-- Go to workspace group -1/+1
hl.bind("CTRL + SUPER + mouse_down", hl.dsp.focus({ workspace = "-10" }))
hl.bind("CTRL + SUPER + mouse_up", hl.dsp.focus({ workspace = "+10" }))

-- Move window to workspace -1/+1
hl.bind("SUPER + ALT + Page_Up", hl.dsp.window.move({ workspace = "-1" }), { repeating = true })
hl.bind("SUPER + ALT + Page_Down", hl.dsp.window.move({ workspace = "+1" }), { repeating = true })
hl.bind("SUPER + ALT + mouse_down", hl.dsp.window.move({ workspace = "-1" }))
hl.bind("SUPER + ALT + mouse_up", hl.dsp.window.move({ workspace = "+1" }))
hl.bind("CTRL + SUPER + SHIFT + right", hl.dsp.window.move({ workspace = "+1" }), { repeating = true })
hl.bind("CTRL + SUPER + SHIFT + left", hl.dsp.window.move({ workspace = "-1" }), { repeating = true })

-- Move window to/from special workspace
hl.bind("CTRL + SUPER + SHIFT + up", hl.dsp.window.move({ workspace = "special:special" }))
hl.bind("CTRL + SUPER + SHIFT + down", hl.dsp.window.move({ workspace = "e+0" }))
hl.bind("SUPER + ALT + S", hl.dsp.window.move({ workspace = "special:special" }))

-- Window groups
hl.bind(vars.kbWindowGroupCycleNext, hl.dsp.window.cycle_next(), { repeating = true })
hl.bind(vars.kbWindowGroupCyclePrev, hl.dsp.window.cycle_next(), { repeating = true })
hl.bind("CTRL + ALT + Tab", hl.dsp.group.next(), { repeating = true })
hl.bind("CTRL + SHIFT + ALT + Tab", hl.dsp.group.prev(), { repeating = true })
hl.bind(vars.kbToggleGroup, hl.dsp.group.toggle())
hl.bind(vars.kbUngroup, hl.dsp.window.move({ out_of_group = true }))
hl.bind("SUPER + SHIFT + Comma", hl.dsp.group.lock_active())

-- Window actions
hl.bind("SUPER + left", hl.dsp.focus({ direction = "left" }))
hl.bind("SUPER + right", hl.dsp.focus({ direction = "right" }))
hl.bind("SUPER + up", hl.dsp.focus({ direction = "up" }))
hl.bind("SUPER + down", hl.dsp.focus({ direction = "down" }))
hl.bind("SUPER + SHIFT + left", hl.dsp.window.move({ direction = "left" }))
hl.bind("SUPER + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind("SUPER + SHIFT + up", hl.dsp.window.move({ direction = "up" }))
hl.bind("SUPER + SHIFT + down", hl.dsp.window.move({ direction = "down" }))
hl.bind("SUPER + Minus", hl.dsp.window.resize(fn.resize_active_window(-10, 0)), { repeating = true })
hl.bind("SUPER + Equal", hl.dsp.window.resize(fn.resize_active_window(10, 0)), { repeating = true })
hl.bind("SUPER + SHIFT + Minus", hl.dsp.window.resize(fn.resize_active_window(0, -10)), { repeating = true })
hl.bind("SUPER + SHIFT + Equal", hl.dsp.window.resize(fn.resize_active_window(0, 10)), { repeating = true })
hl.bind("SUPER + ALT + left", hl.dsp.window.resize(fn.resize_active_window(-10, 0)), { repeating = true })
hl.bind("SUPER + ALT + right", hl.dsp.window.resize(fn.resize_active_window(10, 0)), { repeating = true })
hl.bind("SUPER + ALT + up", hl.dsp.window.resize(fn.resize_active_window(0, -10)), { repeating = true })
hl.bind("SUPER + ALT + down", hl.dsp.window.resize(fn.resize_active_window(0, 10)), { repeating = true })

hl.bind("SUPER + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(vars.kbMoveWindow, hl.dsp.window.drag(), { mouse = true })
hl.bind("SUPER + mouse:273", hl.dsp.window.resize(), { mouse = true })
hl.bind(vars.kbResizeWindow, hl.dsp.window.resize(), { mouse = true })
hl.bind("CTRL + SUPER + Backslash", hl.dsp.window.center())
hl.bind("CTRL + SUPER + ALT + Backslash", hl.dsp.window.resize(fn.resize_by_screen(55, 70)))
hl.bind("CTRL + SUPER + ALT + Backslash", hl.dsp.window.center())
hl.bind(vars.kbWindowPip, function()
	local a = hl.get_active_window()
	if a then
		local pip = fn.move_actions(a) or {}
		table.insert(pip, 1, hl.dsp.window.float())
		table.insert(pip, hl.dsp.window.pin({ window = "address:" .. a.address }))

		for _, x in ipairs(pip) do
			hl.dispatch(x)
		end
	end
end)
hl.bind(vars.kbPinWindow, hl.dsp.window.pin())
hl.bind(vars.kbWindowFullscreen, hl.dsp.window.fullscreen({ mode = "fullscreen" }))
hl.bind(vars.kbWindowBorderedFullscreen, hl.dsp.window.fullscreen({ mode = "maximized" }))
hl.bind(vars.kbToggleWindowFloating, hl.dsp.window.float())
hl.bind(vars.kbCloseWindow, hl.dsp.window.close())

-- Special workspace toggles
hl.bind(vars.kbSpecialWs, fn.toggle_special_ws("special"))
hl.bind(vars.kbSystemMonitorWs, fn.toggle_special_ws("sysmon"))
hl.bind(vars.kbMusicWs, fn.toggle_special_ws("music"))
hl.bind(vars.kbCommunicationWs, fn.toggle_special_ws("communication"))
hl.bind(vars.kbTodoWs, fn.toggle_special_ws("todo"))

-- Apps
hl.bind(vars.kbTerminal, hl.dsp.exec_cmd(vars.terminal))
hl.bind(vars.kbBrowser, hl.dsp.exec_cmd(vars.browser))
hl.bind(vars.kbEditor, hl.dsp.exec_cmd(vars.editor))
hl.bind(vars.kbFileExplorer, hl.dsp.exec_cmd(vars.fileExplorer))
hl.bind("CTRL + ALT + V", hl.dsp.exec_cmd(vars.audioSettings))

-- Utilities
hl.bind("Print", hl.dsp.exec_cmd("qs ipc -c apriell call screenshot begin"), { locked = true })
hl.bind("SUPER + SHIFT + S", hl.dsp.exec_cmd("bash -c 'hyprpicker -rz & picker=$!; trap \"kill $picker 2>/dev/null\" EXIT; sleep .2; geometry=$(slurp) || exit; grim -g \"$geometry\" - | wl-copy --type image/png'"))
hl.bind("SUPER + ALT + R", hl.dsp.exec_cmd("caelestia record -s"))
hl.bind("CTRL + ALT + R", hl.dsp.exec_cmd("caelestia record"))
hl.bind("SUPER + SHIFT + ALT + R", hl.dsp.exec_cmd("caelestia record -r"))
hl.bind("SUPER + SHIFT + C", hl.dsp.exec_cmd("hyprpicker -a"))

-- Volumehl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("SUPER + SHIFT + M", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd(
		"wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%+"
	),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd(
		"wpctl set-mute @DEFAULT_AUDIO_SOURCE@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%-"
	),
	{ locked = true, repeating = true }
)

-- Clipboard and emoji picker
hl.bind("SUPER + V", hl.dsp.exec_cmd("pkill fuzzel || caelestia clipboard"))
hl.bind("SUPER + ALT + V", hl.dsp.exec_cmd("pkill fuzzel || caelestia clipboard -d"))
hl.bind("SUPER + Period", hl.dsp.exec_cmd("pkill fuzzel || caelestia emoji -p"))
hl.bind("SUPER + CTRL + S", hl.dsp.exec_cmd("qs ipc -c apriell call snippets toggle"))
hl.bind("SUPER + CTRL + P", hl.dsp.exec_cmd("qs ipc -c apriell call passwords toggle"))
hl.bind("SUPER + T", hl.dsp.exec_cmd("qs ipc -c apriell call translate toggle"))
hl.bind(
	"CTRL + SHIFT + ALT + V",
	hl.dsp.exec_cmd("sleep 0.5s && ydotool type -d 1 '$(cliphist list | head -1 | cliphist decode)"),
	{ locked = true }
)

-- Testing
hl.bind(
	"SUPER + ALT + F12",
	hl.dsp.exec_cmd(
		"notify-send -u low -i dialog-information-symbolic 'Test notification' "
			.. [["Here's a really long message to test truncation and wrapping\nYou can middle click or flick this notification to dismiss it!"]]
			.. " -a 'Shell' -A 'Test1=I got it!' -A 'Test2=Another action'"
	)
)
