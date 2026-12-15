vim.cmd("highlight clear")
if vim.fn.exists("syntax_on") == 1 then
	vim.cmd("syntax reset")
end
vim.g.colors_name = "apriell"

local dark = vim.o.background == "dark"
local p = dark and {
	bg = "#2e2d2a", alt = "#35342f", surface = "#3a3935", fg = "#dedbd2",
	sub = "#9a978f", overlay = "#6a675f", sel = "#4a4640", find = "#5a4220",
	red = "#e07070", orange = "#f08a24", gold = "#f5b13d", pine = "#8fbf7a",
	blue = "#7fb0d4", pink = "#d58aa6", teal = "#7fb5b0",
} or {
	bg = "#e4e1d8", alt = "#dcd9cf", surface = "#d4d1c8", fg = "#26241f",
	sub = "#5f5b52", overlay = "#9a968c", sel = "#c9c4b4", find = "#e8c48a",
	red = "#b03030", orange = "#b8601a", gold = "#8a6a14", pine = "#4a7a3a",
	blue = "#3d6e96", pink = "#8f4568", teal = "#3f7a75",
}
local function d(a, b)
	return dark and a or b
end
local function hl(group, opts)
	vim.api.nvim_set_hl(0, group, opts)
end

hl("Normal", { fg = p.fg, bg = p.bg })
hl("NormalNC", { fg = p.fg, bg = p.bg })
hl("NormalFloat", { fg = p.fg, bg = p.bg })
hl("FloatBorder", { fg = p.fg, bg = p.bg })
hl("Cursor", { fg = p.bg, bg = p.orange })
hl("CursorLine", { bg = p.alt })
hl("CursorLineNr", { fg = p.orange, bold = true })
hl("LineNr", { fg = p.overlay })
hl("SignColumn", { bg = p.bg })
hl("ColorColumn", { bg = p.alt })
hl("Visual", { bg = p.sel })
hl("Search", { bg = p.find })
hl("IncSearch", { fg = p.bg, bg = p.orange, bold = true })
hl("MatchParen", { fg = p.orange, bold = true, underline = true })
hl("NonText", { fg = p.overlay })
hl("EndOfBuffer", { fg = p.bg })
hl("Whitespace", { fg = p.surface })
hl("Folded", { fg = p.sub, bg = p.alt })
hl("Directory", { fg = p.blue, bold = true })
hl("Title", { fg = p.orange, bold = true })
hl("WinSeparator", { fg = p.overlay })
hl("ErrorMsg", { fg = p.red, bold = true })
hl("WarningMsg", { fg = p.gold })
hl("MoreMsg", { fg = p.pine })
hl("Question", { fg = p.orange })

hl("StatusLine", { fg = p.bg, bg = p.fg, bold = true })
hl("StatusLineNC", { fg = p.sub, bg = p.surface })
hl("TabLine", { fg = p.sub, bg = p.surface })
hl("TabLineSel", { fg = p.bg, bg = p.orange, bold = true })
hl("TabLineFill", { bg = p.surface })
hl("TabLineActive", { fg = p.bg, bg = p.orange, bold = true })
hl("TabLineInactive", { fg = p.sub, bg = p.surface })
hl("TabLineSepActive", { fg = p.orange, bg = p.surface })
hl("TabLineSepInactive", { fg = p.surface, bg = p.surface })

hl("Pmenu", { fg = p.fg, bg = p.alt })
hl("PmenuSel", { fg = p.bg, bg = p.fg })
hl("PmenuSbar", { bg = p.surface })
hl("PmenuThumb", { bg = p.overlay })

hl("Comment", { fg = p.sub, italic = true })
hl("Constant", { fg = p.orange })
hl("String", { fg = p.pine })
hl("Character", { fg = p.pine })
hl("Number", { fg = p.orange })
hl("Boolean", { fg = p.orange })
hl("Identifier", { fg = p.fg })
hl("Function", { fg = p.blue })
hl("Statement", { fg = p.red })
hl("Operator", { fg = p.sub })
hl("PreProc", { fg = p.gold })
hl("Type", { fg = p.gold })
hl("Special", { fg = p.orange })
hl("Delimiter", { fg = p.sub })
hl("Todo", { fg = p.bg, bg = p.gold, bold = true })
hl("Error", { fg = p.red, bold = true })
hl("Underlined", { fg = p.blue, underline = true })

hl("@variable", { fg = p.fg })
hl("@variable.builtin", { fg = p.red })
hl("@property", { fg = p.fg })
hl("@constructor", { fg = p.gold })
hl("@punctuation", { fg = p.sub })
hl("@tag", { fg = p.red })
hl("@tag.attribute", { fg = p.orange })
hl("@markup.heading", { fg = p.orange, bold = true })
hl("@markup.link", { fg = p.blue, underline = true })
hl("@markup.raw", { fg = p.pine })

hl("DiagnosticError", { fg = p.red })
hl("DiagnosticWarn", { fg = p.gold })
hl("DiagnosticInfo", { fg = p.blue })
hl("DiagnosticHint", { fg = p.teal })
hl("DiagnosticOk", { fg = p.pine })
hl("DiagnosticUnderlineError", { undercurl = true, sp = p.red })
hl("DiagnosticUnderlineWarn", { undercurl = true, sp = p.gold })
hl("DiagnosticUnderlineInfo", { undercurl = true, sp = p.blue })
hl("DiagnosticUnderlineHint", { undercurl = true, sp = p.teal })

hl("DiffAdd", { bg = d("#3a4a30", "#cfdcc0") })
hl("DiffChange", { bg = d("#3a4048", "#c8d4dc") })
hl("DiffDelete", { bg = d("#4a3030", "#e6c4c0") })
hl("DiffText", { bg = d("#4a5a68", "#b4c8d6") })
hl("GitSignsAdd", { fg = p.pine })
hl("GitSignsChange", { fg = p.gold })
hl("GitSignsDelete", { fg = p.red })
