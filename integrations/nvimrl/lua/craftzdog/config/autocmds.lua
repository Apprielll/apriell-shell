-- Basic autocommands
local augroup = vim.api.nvim_create_augroup("UserConfig", { clear = true })
vim.g.autosave_enabled = true

-- Turn off paste mode when leaving insert
vim.api.nvim_create_autocmd("InsertLeave", {
	group = augroup,
	pattern = "*",
	command = "set nopaste",
})

-- Highlight the current line on only the active buffer
local cursorline_group = vim.api.nvim_create_augroup("CursorLine", { clear = true })
vim.api.nvim_create_autocmd({ "VimEnter", "WinEnter", "BufWinEnter" }, {
	group = cursorline_group,
	pattern = "*",
	command = "setlocal cursorline",
})
vim.api.nvim_create_autocmd("WinLeave", {
	group = cursorline_group,
	pattern = "*",
	command = "setlocal nocursorline",
})

-- Highlight yanked text
vim.api.nvim_create_autocmd("TextYankPost", {
	group = augroup,
	callback = function()
		vim.highlight.on_yank()
	end,
})

vim.api.nvim_create_autocmd({ "TextChanged", "InsertLeave" }, {
	group = augroup,
	callback = function(ev)
		if not vim.g.autosave_enabled then
			return
		end

		local bufnr = ev.buf
		if not vim.api.nvim_buf_is_valid(bufnr) then
			return
		end

		local buf = vim.bo[bufnr]
		if buf.buftype ~= "" or not buf.modifiable or buf.readonly or not buf.modified then
			return
		end

		if vim.api.nvim_buf_get_name(bufnr) == "" then
			return
		end

		local ok, err = pcall(vim.api.nvim_buf_call, bufnr, function()
			vim.cmd("silent update")
		end)
		if not ok then
			vim.notify("Auto-save failed: " .. err, vim.log.levels.WARN)
		end
	end,
})

-- Custom filetypes
vim.filetype.add({
	extension = {
		mjml = "html",
	},
})
