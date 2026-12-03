local keymap = vim.keymap
local opts = { noremap = true, silent = true }

-- Do things without updating the registers
keymap.set("n", "x", '"_x')
keymap.set("n", "<Leader>p", '"0p')
keymap.set("n", "<Leader>P", '"0P')
keymap.set("v", "<Leader>p", '"0p')
keymap.set("n", "<Leader>c", '"_c')
keymap.set("n", "<Leader>C", '"_C')
keymap.set("v", "<Leader>c", '"_c')
keymap.set("v", "<Leader>C", '"_C')
keymap.set("n", "<Leader>d", '"_d')
keymap.set("n", "<Leader>D", '"_D')
keymap.set("v", "<Leader>d", '"_d')
keymap.set("v", "<Leader>D", '"_D')

-- Increment/decrement
keymap.set("n", "+", "<C-a>")
keymap.set("n", "-", "<C-x>")

-- Delete a word backwards
keymap.set("n", "dw", 'vb"_d')

-- Select all
keymap.set("n", "<C-a>", "gg<S-v>G")

-- Disable continuations
keymap.set("n", "<Leader>o", "o<Esc>^Da", opts)
keymap.set("n", "<Leader>O", "O<Esc>^Da", opts)

-- Jumplist
keymap.set("n", "<C-m>", "<C-i>", opts)

-- New tab
keymap.set("n", "te", ":tabedit<CR>")
keymap.set("n", "<tab>", ":tabnext<CR>", opts)
keymap.set("n", "<s-tab>", ":tabprev<CR>", opts)
-- Split window
keymap.set("n", "<leader>ss", ":split<Return>", opts)
keymap.set("n", "<leader>sv", ":vsplit<Return>", opts)
for _, old_mapping in ipairs({ "s", "ss", "sv", "sh", "sj", "sk", "sl", "<Esc>" }) do
	pcall(keymap.del, "n", old_mapping)
end

keymap.set("n", "<C-h>", "<cmd>TmuxNavigateLeft<cr>", opts)
keymap.set("n", "<C-j>", "<cmd>TmuxNavigateDown<cr>", opts)
keymap.set("n", "<C-k>", "<cmd>TmuxNavigateUp<cr>", opts)
keymap.set("n", "<C-l>", "<cmd>TmuxNavigateRight<cr>", opts)
keymap.set("n", "<Esc>", "<cmd>nohlsearch<cr>", opts)
keymap.set({ "i", "x", "s", "c" }, "<leader><leader>", "<Esc>", { desc = "Return to normal mode" })
keymap.set("t", "<leader><leader>", "<C-\\><C-n>", { desc = "Return to normal mode" })
keymap.set(
	{ "n", "i", "x", "s", "c", "o" },
	"<C-s>",
	"<Esc><cmd>update<CR>",
	{ desc = "Save and return to Normal mode", silent = true }
)
keymap.set("t", "<C-s>", "<C-\\><C-n>", { desc = "Return to Normal mode" })

-- Toggle inlay hints
keymap.set("n", "<leader>i", function()
	-- require("craftzdog.lsp").toggleInlayHints()
end)

-- Yank current file path
keymap.set("n", "<leader>yf", function()
	require("craftzdog.utils.editor").yank_relative_path()
end, { desc = "Yank relative path" })

keymap.set("n", "<leader>yp", function()
	require("craftzdog.utils.editor").yank_absolute_path()
end, { desc = "Yank absolute path" })

keymap.set("n", "<leader>yl", function()
	require("craftzdog.utils.editor").yank_relative_path_with_line()
end, { desc = "Yank relative path with line" })

keymap.set("v", "<leader>cc", ":<C-u>lua require('craftzdog.utils.editor').copy_as_codeblock()<CR>")

keymap.set("n", "<leader>j", function()
	require("craftzdog.utils.editor").open_package_json()
end, { desc = "Open package.json in floating window" })

keymap.set("n", "<leader>bd", function()
	require("craftzdog.utils.editor").delete_hidden_buffers()
end, { desc = "Delete hidden buffers" })
