local icons = Craftzdog.icons
local lualine_utils = require("craftzdog.utils.lualine")
local lazygit_utils = require("craftzdog.utils.lazygit")

vim.cmd.colorscheme("apriell")

require("mini.icons").setup()
require("mini.icons").mock_nvim_web_devicons()

require("craftzdog.utils.tabline").setup()
vim.o.showtabline = 1
vim.o.tabline = "%!v:lua.require('craftzdog.utils.tabline').render()"

require("snacks").setup({
	indent = { enabled = true },
	scroll = { enabled = false },
	explorer = {
		enabled = true,
		replace_netrw = false,
	},
	picker = {
		enabled = true,
		sources = {
			files = { hidden = true, layout = { preset = "minimal", preview = false } },
			grep = { hidden = true, layout = { preset = "minimal", preview = false } },
			explorer = {
				layout = { preset = "minimal", preview = false },
				jump = { close = true },
			},
		},
		layouts = {
			default = {
				layout = {
					width = 0.78,
					min_width = 72,
					max_width = 120,
					height = 0.76,
					min_height = 12,
				},
			},
			minimal = {
				preview = false,
				layout = {
					box = "vertical",
					backdrop = false,
					width = 0.78,
					min_width = 72,
					max_width = 120,
					height = 0.76,
					min_height = 12,
					border = "none",
					title = "{title} {live} {flags}",
					title_pos = "center",
					{ win = "input", height = 1, border = "none" },
					{ win = "list", border = "none" },
				},
			},
		},
	},
	notifier = { enabled = true },
	statuscolumn = { enabled = true },
	words = { enabled = true },
	lazygit = {
		enabled = true,
		configure = true,
		config = {

			os = {
				edit = lazygit_utils.edit_command(),
				editAtLine = lazygit_utils.edit_command({ at_line = true }),
			},
		},
		theme = {
			activeBorderColor = { fg = "WarningMsg", bold = true },
		},
	},
})

local function set_picker_highlights()
	local normal = vim.api.nvim_get_hl(0, { name = "Normal", link = false })
	local border = vim.api.nvim_get_hl(0, { name = "FloatBorder", link = false })
	for _, group in ipairs({
		"SnacksPickerNormalFloat",
		"SnacksPickerInput",
		"SnacksPickerList",
		"SnacksPickerPreview",
	}) do
		vim.api.nvim_set_hl(0, group, { fg = normal.fg, bg = "NONE" })
	end
	vim.api.nvim_set_hl(0, "SnacksPickerBorder", { fg = border.fg, bg = "NONE" })
	vim.api.nvim_set_hl(0, "SnacksPickerTitle", { link = "Title" })
	vim.api.nvim_set_hl(0, "SnacksPickerPreviewTitle", { link = "Title" })
end

set_picker_highlights()
vim.api.nvim_create_autocmd("ColorScheme", {
	group = vim.api.nvim_create_augroup("SnacksPickerTheme", { clear = true }),
	callback = set_picker_highlights,
})

require("tiny-cmdline").setup({
	position = {
		y = "20%",
	},
})

local function statusline_mode(accent)
	return {
		a = { fg = "#26241f", bg = accent, gui = "bold" },
		b = { fg = "#f0ede4", bg = "#3a3935", gui = "bold" },
		c = { fg = "#26241f", bg = "#dedbd2", gui = "bold" },
		x = { fg = "#26241f", bg = "#dedbd2", gui = "bold" },
		y = { fg = "#f0ede4", bg = "#3a3935", gui = "bold" },
		z = { fg = "#26241f", bg = accent, gui = "bold" },
	}
end

local statusline_theme = {
	normal = statusline_mode("#dedbd2"),
	insert = statusline_mode("#8fbf7a"),
	visual = statusline_mode("#f5b13d"),
	replace = statusline_mode("#e07070"),
	command = statusline_mode("#7fb0d4"),
	inactive = statusline_mode("#d4d1c8"),
}

require("lualine").setup({
	options = {
		theme = statusline_theme,
		globalstatus = true,
		disabled_filetypes = { statusline = { "dashboard", "alpha", "ministarter", "snacks_dashboard" } },
		refresh = {
			events = {
				"WinEnter",
				"BufEnter",
				"BufWritePost",
				"SessionLoadPost",
				"FileChangedShellPost",
				"VimResized",
				"Filetype",
				"CursorMoved",
				"ModeChanged",

				"RecordingEnter",
				"RecordingLeave",
			},
		},
	},
	sections = {
		lualine_a = { "mode" },
		lualine_b = { "branch" },

		lualine_c = {
			lualine_utils.root_dir(),
			{ "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
			{
				lualine_utils.pretty_path({
					length = 0,
					relative = "cwd",
					modified_hl = "MatchParen",
					directory_hl = "",
					filename_hl = "Bold",
					modified_sign = "",
					readonly_icon = " 󰌾 ",
				}),
			},
		},
		lualine_x = {
			lualine_utils.macro_recording(),
			{
				"diagnostics",
				symbols = {
					error = icons.diagnostics.Error,
					warn = icons.diagnostics.Warn,
					info = icons.diagnostics.Info,
					hint = icons.diagnostics.Hint,
				},
			},
			{
				"diff",
				symbols = {
					added = icons.git.added,
					modified = icons.git.modified,
					removed = icons.git.removed,
				},
				source = function()
					local gitsigns = vim.b.gitsigns_status_dict
					if gitsigns then
						return {
							added = gitsigns.added,
							modified = gitsigns.changed,
							removed = gitsigns.removed,
						}
					end
				end,
			},
		},
		lualine_y = {
			{ "progress", separator = " ", padding = { left = 1, right = 1 } },
		},
		lualine_z = {
			{ "location", padding = { left = 1, right = 1 } },
		},
	},
})

require("incline").setup({
	window = {
		margin = { vertical = 0, horizontal = 1 },
		zindex = 10,
	},
	hide = {
		cursorline = "smart",
	},
	render = function(props)
		local filename = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(props.buf), ":t")
		if vim.bo[props.buf].modified then
			filename = "[+] " .. filename
		end

		local icon, hl = MiniIcons.get("file", filename)
		return { { icon, group = hl }, { " " }, { filename } }
	end,
})

require("codediff").setup({
	explorer = {
		width = 50,
		auto_open_on_cursor = true,
		view_mode = "tree",
		line_stats = {
			enabled = true,
		},
	},
	diff = {
		compact = true,
		compact_context_lines = 8,
		compact_sync_folds = true,
	},
	keymaps = {
		view = {},
	},
})

vim.diagnostic.config({
	underline = true,
	virtual_text = {
		spacing = 4,
		source = "if_many",
		prefix = "●",
		format = function(diagnostic)
			return string.format("%s (%s: %s)", diagnostic.message, diagnostic.source, diagnostic.code)
		end,
	},
	severity_sort = true,
	signs = {
		text = {
			[vim.diagnostic.severity.ERROR] = icons.diagnostics.Error,
			[vim.diagnostic.severity.WARN] = icons.diagnostics.Warn,
			[vim.diagnostic.severity.HINT] = icons.diagnostics.Hint,
			[vim.diagnostic.severity.INFO] = icons.diagnostics.Info,
		},
	},
})
