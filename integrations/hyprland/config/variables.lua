local scheme = require("scheme.current")

return {
	------------------
	---- HYPRLAND ----
	------------------

	-- Apps
	terminal = "foot",
	browser = "/mnt/shared/apps/zen/zen --profile /mnt/shared/apps/zen-profile",
	editor = "codium",
	fileExplorer = "thunar",
	audioSettings = "pavucontrol",

	-- Touchpad
	touchpadDisableTyping = true,
	gestureFingers = 3,
	workspaceSwipeFingers = 4,
	gestureFingersMore = 4,

	-- Blur
	blurEnabled = true,
	blurSpecialWs = false,
	blurPopups = true,
	blurInputMethods = true,
	blurSize = 8,
	blurPasses = 2,
	blurXray = false,

	-- Shadow
	shadowEnabled = true,
	shadowRange = 15,
	shadowRenderPower = 4,
	shadowColour = "rgba(00000066)",

	-- Gaps
	workspaceGaps = 8,
	windowGapsIn = 8,
	windowGapsOut = 8,
	singleWindowGapsOut = 8,

	-- Window styling
	windowOpacity = 0.95,
	windowRounding = 0,
	windowBorderSize = 1,
	activeWindowBorderColour = "rgba(ffffffe6)",
	inactiveWindowBorderColour = "rgba(" .. scheme.onSurfaceVariant .. "11)",

	-- Misc
	volumeStep = 10,
	cursorTheme = "sweet-cursors",
	cursorSize = 24,
	sleepGestureCmd = "/usr/bin/python3 /home/wreana/.config/quickshell/apriell/helpers/Idle.py suspend",

	------------------
	---- KEYBINDS ----
	------------------

	-- Workspaces
	kbMoveWinToWs = "SUPER + SHIFT",
	kbMoveWinToWsGroup = "CTRL + SUPER + ALT",
	kbGoToWs = "SUPER",
	kbGoToWsGroup = "CTRL + SUPER",
	kbNextWs = "CTRL + SUPER + Right",
	kbPrevWs = "CTRL + SUPER + Left",

	-- Window Group
	kbWindowGroupCycleNext = "ALT_L + TAB",
	kbWindowGroupCyclePrev = "SHIFT + ALT + TAB",
	kbUngroup = "SUPER + U",
	kbToggleGroup = "SUPER + Comma",

	-- Window Action
	kbMoveWindow = "SUPER + Z",
	kbResizeWindow = "SUPER + X",
	kbWindowPip = "SUPER + ALT + backslash",
	kbPinWindow = "SUPER + P",
	kbWindowFullscreen = "SUPER + F",
	kbWindowBorderedFullscreen = "SUPER + ALT + F",
	kbToggleWindowFloating = "SUPER + ALT + space",
	kbCloseWindow = "SUPER + Q",

	-- Special workspaces toggles
	kbSpecialWs = "SUPER + S",
	kbSystemMonitorWs = "CTRL + SHIFT + Escape",
	kbMusicWs = "SUPER + M",
	kbCommunicationWs = "SUPER + D",
	kbTodoWs = "SUPER + R",

	-- Apps
	kbTerminal = "SUPER + Return",
	kbBrowser = "SUPER + W",
	kbEditor = "SUPER + C",
	kbFileExplorer = "SUPER + E",

	-- Own macro
	kbToggleMacro = "SUPER + P",
	kbBadhealt = "ALT_L",
	kbShiftBadhealt = "SHIFT + ALT_L",
	kbStartMacro = "BRACKETRIGHT",
	kbShiftStartMacro = "SHIFT + BRACKETRIGHT",
	kbOwnLyricOverlay = "SUPER + ALT+ O",
}
