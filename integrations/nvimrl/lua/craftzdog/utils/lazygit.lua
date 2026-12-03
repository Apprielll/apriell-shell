local M = {}

local origin_win = nil

function M.open()
	origin_win = vim.api.nvim_get_current_win()
	Snacks.lazygit()
end

function M.focus_origin()
	if origin_win and vim.api.nvim_win_is_valid(origin_win) then
		pcall(vim.api.nvim_set_current_win, origin_win)
	end
end

local nvim_server = 'nvim --server "$NVIM"'

local focus_launch_pane = nvim_server
	.. [[ --remote-send '<Cmd>lua require("craftzdog.utils.lazygit").focus_origin()<CR>']]

function M.edit_command(opts)
	local at_line = opts and opts.at_line

	local outside_neovim = at_line and "nvim +{{line}} -- {{filename}}" or "nvim -- {{filename}}"

	local inside_neovim = {
		nvim_server .. ' --remote-send "q"',
		focus_launch_pane,
		nvim_server .. " --remote {{filename}}",
	}
	if at_line then
		inside_neovim[#inside_neovim + 1] = nvim_server .. ' --remote-send ":{{line}}<CR>"'
	end

	return ('begin; if test -z "$NVIM"; %s; else; %s; end; end'):format(
		outside_neovim,
		table.concat(inside_neovim, "; ")
	)
end

return M
