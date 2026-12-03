-- Apriell transparent-window rules; merge into the active Hyprland rules file.
hl.window_rule({
	match = { class = "^(thunar|Thunar)$" },
	tag = "+float_60_70",
	opacity = "0.84 override",
})
hl.window_rule({
	match = { class = "^(spotify|Spotify)$" },
	opacity = "0.84 override",
})
