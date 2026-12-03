-- Mapping descriptions use [bracketed] letters in the same case as the keys,
-- e.g. "[c]ode [r]ename" => <leader>cr. They surface in which-key.
-- Leader is set in edlwang/init.lua (single source of truth), not here.

--
-- Editor / built-in keybinds
--
vim.keymap.set("n", "<leader>ex", vim.cmd.Ex, { desc = "[ex]plore (netrw file explorer)" })

-- moving selections
vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv", { desc = "Move selection down ([J])" })
vim.keymap.set("v", "K", ":m '<-2<CR>gv=gv", { desc = "Move selection up ([K])" })

-- half page jumping center cursor
vim.keymap.set("n", "<C-d>", "<C-d>zz", { desc = "Scroll half-page [d]own (centered)" })
vim.keymap.set("n", "<C-u>", "<C-u>zz", { desc = "Scroll half-page [u]p (centered)" })

-- keep search terms in middle
vim.keymap.set("n", "n", "nzzzv", { desc = "[n] next search match (centered)" })
vim.keymap.set("n", "N", "Nzzzv", { desc = "[N] previous search match (centered)" })

-- paste over keeping register same
vim.keymap.set("x", "<leader>p", '"_dP', { desc = "[p]aste over selection (keep register)" })

-- copy to clipboard
vim.keymap.set("n", "<leader>y", '"+y', { desc = "[y]ank to system clipboard" })
vim.keymap.set("n", "<leader>Y", '"+Y', { desc = "[Y]ank line to system clipboard" })
vim.keymap.set("v", "<leader>y", '"+y', { desc = "[y]ank to system clipboard" })

-- delete to null register
vim.keymap.set("n", "<leader>d", '"_d', { desc = "[d]elete to null register" })
vim.keymap.set("v", "<leader>d", '"_d', { desc = "[d]elete to null register" })

-- Keybinds to make split navigation easier.
--  Use CTRL+<hjkl> to switch between windows
--
--  See `:help wincmd` for a list of all window commands
vim.keymap.set("n", "<C-h>", "<C-w><C-h>", { desc = "Focus window left ([h])" })
vim.keymap.set("n", "<C-l>", "<C-w><C-l>", { desc = "Focus window right ([l])" })
vim.keymap.set("n", "<C-j>", "<C-w><C-j>", { desc = "Focus window down ([j])" })
vim.keymap.set("n", "<C-k>", "<C-w><C-k>", { desc = "Focus window up ([k])" })

-- re-indent whole file (Vim indent engine; distinct from <leader>cf formatter)
vim.keymap.set("n", "<leader>ci", "<S-g>vgg=", { desc = "[c]ode [i]ndent (re-indent whole file)" })

-- toggle wrap
vim.keymap.set("n", "<leader>tw", "<cmd>set wrap!<cr>", { desc = "[t]oggle [w]rap" })

-- window resizing
vim.keymap.set("n", "<leader>wk", "<C-w>+", { desc = "[w]indow height up ([k])" })
vim.keymap.set("n", "<leader>wj", "<C-w>-", { desc = "[w]indow height down ([j])" })
vim.keymap.set("n", "<leader>wl", "<C-w>>", { desc = "[w]indow width up ([l])" })
vim.keymap.set("n", "<leader>wh", "<C-w><", { desc = "[w]indow width down ([h])" })

-- line appending
vim.keymap.set("n", "J", "mzJ`z", { desc = "[J]oin line below (keep cursor)" })

--
-- Plugin keybinds
--
-- Plugin modules are required lazily inside callbacks so this file can be
-- loaded before the plugins themselves. For plugins that declare a lazy
-- trigger (cmd/keys/event/ft), the require fires on first keypress and loads
-- the plugin on demand; for plugins with no trigger (telescope, harpoon,
-- neo-tree) it just defers the require until after they've already loaded at
-- startup, keeping this file order-independent either way.
--
-- A few mappings necessarily live with their plugins and are NOT here:
--   * LSP maps (gd, gr, <leader>cr, <leader>ca, <leader>th, ...) are
--     buffer-local, set on LspAttach in plugins/lsp-config.lua
--   * nvim-cmp completion-menu maps (<C-n>, <C-y>, ...) are internal to cmp,
--     in plugins/cmp.lua
--   * toggleterm's open mapping (<leader>tt) is a plugin option, set in
--     plugins/toggleterm.lua
--   * which-key's <leader>? buffer-local-keymaps popup is a plugin option, set
--     in plugins/whichkey.lua

-- telescope
vim.keymap.set("n", "<leader>ff", function()
	require("telescope.builtin").find_files()
end, { desc = "[f]ind [f]iles (Telescope)" })
vim.keymap.set("n", "<leader>fg", function()
	require("telescope.builtin").live_grep()
end, { desc = "[f]ind by [g]rep (live, Telescope)" })
vim.keymap.set("n", "<leader>fG", function()
	require("telescope.builtin").git_files()
end, { desc = "[f]ind [G]it files (Telescope)" })
vim.keymap.set("n", "<leader>fw", function()
	require("telescope.builtin").grep_string({ search = vim.fn.input("Grep > ") })
end, { desc = "[f]ind [w]ord (prompt grep)" })
vim.keymap.set("n", "<leader>fd", function()
	require("telescope.builtin").diagnostics()
end, { desc = "[f]ind [d]iagnostics (Telescope)" })
vim.keymap.set("n", "<leader>fb", function()
	require("telescope.builtin").buffers()
end, { desc = "[f]ind [b]uffers (Telescope)" })
vim.keymap.set("n", "<leader>fr", function()
	require("telescope.builtin").resume()
end, { desc = "[f]ind [r]esume (last picker)" })
vim.keymap.set("n", "<leader>fo", function()
	require("telescope.builtin").oldfiles()
end, { desc = "[f]ind [o]ldfiles (recent)" })
vim.keymap.set("n", "<leader>fh", function()
	require("telescope.builtin").help_tags()
end, { desc = "[f]ind [h]elp tags (Telescope)" })
vim.keymap.set("n", "<leader>fk", function()
	require("telescope.builtin").keymaps()
end, { desc = "[f]ind [k]eymaps (Telescope)" })
vim.keymap.set("n", "<leader>ft", "<cmd>TodoTelescope<cr>", { desc = "[f]ind [t]odo comments (Telescope)" })
vim.keymap.set("n", "<leader>/", function()
	require("telescope.builtin").current_buffer_fuzzy_find()
end, { desc = "Fuzzy find in current buffer ([/])" })

-- harpoon
vim.keymap.set("n", "<leader>ha", function()
	require("harpoon"):list():add()
end, { desc = "[h]arpoon [a]dd file" })
vim.keymap.set("n", "<leader>hm", function()
	local harpoon = require("harpoon")
	harpoon.ui:toggle_quick_menu(harpoon:list())
end, { desc = "[h]arpoon [m]enu (toggle quick menu)" })
vim.keymap.set("n", "<leader>hh", function()
	require("harpoon"):list():select(1)
end, { desc = "[h]arpoon select 1 ([h])" })
vim.keymap.set("n", "<leader>hj", function()
	require("harpoon"):list():select(2)
end, { desc = "[h]arpoon select 2 ([j])" })
vim.keymap.set("n", "<leader>hk", function()
	require("harpoon"):list():select(3)
end, { desc = "[h]arpoon select 3 ([k])" })
vim.keymap.set("n", "<leader>hl", function()
	require("harpoon"):list():select(4)
end, { desc = "[h]arpoon select 4 ([l])" })
-- Toggle previous & next buffers stored within Harpoon list
vim.keymap.set("n", "<leader>hp", function()
	require("harpoon"):list():prev()
end, { desc = "[h]arpoon [p]revious" })
vim.keymap.set("n", "<leader>hn", function()
	require("harpoon"):list():next()
end, { desc = "[h]arpoon [n]ext" })

-- neo-tree
vim.keymap.set("n", "<leader>tn", "<cmd>Neotree filesystem toggle reveal left<cr>", { desc = "[t]oggle [n]eo-tree" })

-- conform (format buffer; { "n", "x" } => normal, visual)
vim.keymap.set({ "n", "x" }, "<leader>cf", function()
	require("conform").format({ async = true, lsp_format = "fallback" })
end, { desc = "[c]ode [f]ormat buffer" })

-- diagnostics (vim.diagnostic works without an attached LSP)
vim.keymap.set("n", "<leader>cd", vim.diagnostic.open_float, { desc = "[c]ode [d]iagnostic (float)" })
vim.keymap.set("n", "<leader>cq", vim.diagnostic.setloclist, { desc = "[c]ode diagnostics to loclist ([q])" })
-- jump between diagnostics, showing the float and centering the cursor
vim.keymap.set("n", "[d", function()
	vim.diagnostic.jump({ count = -1, float = true })
	vim.cmd("normal! zz")
end, { desc = "Previous [d]iagnostic (centered)" })
vim.keymap.set("n", "]d", function()
	vim.diagnostic.jump({ count = 1, float = true })
	vim.cmd("normal! zz")
end, { desc = "Next [d]iagnostic (centered)" })

-- quickfix list (jump only; wrap around instead of erroring at the ends).
-- The fallback is pcall'd too so an empty list is a quiet no-op, not an E42.
vim.keymap.set("n", "]q", function()
	if not pcall(vim.cmd.cnext) then
		pcall(vim.cmd.cfirst)
	end
end, { desc = "Next [q]uickfix item" })
vim.keymap.set("n", "[q", function()
	if not pcall(vim.cmd.cprev) then
		pcall(vim.cmd.clast)
	end
end, { desc = "Previous [q]uickfix item" })

-- location list (jump only; wrap around instead of erroring at the ends)
vim.keymap.set("n", "]l", function()
	if not pcall(vim.cmd.lnext) then
		pcall(vim.cmd.lfirst)
	end
end, { desc = "Next [l]ocation-list item" })
vim.keymap.set("n", "[l", function()
	if not pcall(vim.cmd.lprev) then
		pcall(vim.cmd.llast)
	end
end, { desc = "Previous [l]ocation-list item" })

-- todo-comments (plugin loads on BufReadPost/BufNewFile in plugins/todocomments.lua)
vim.keymap.set("n", "]t", function()
	require("todo-comments").jump_next()
end, { desc = "Next [t]odo comment" })
vim.keymap.set("n", "[t", function()
	require("todo-comments").jump_prev()
end, { desc = "Previous [t]odo comment" })

-- toggleterm: exit terminal-insert mode
vim.keymap.set("t", "<esc>", [[<C-\><C-n>]], { desc = "Terminal: exit insert mode ([Esc])" })

-- undotree (toggle the undo-history panel)
vim.keymap.set("n", "<leader>tu", "<cmd>UndotreeToggle<cr>", { desc = "[t]oggle [u]ndotree" })

-- fugitive (git)
vim.keymap.set("n", "<leader>gs", "<cmd>Git<cr>", { desc = "[g]it [s]tatus (fugitive)" })

-- gitsigns (in-buffer git hunks; the plugin loads on file open in
-- plugins/gitsigns.lua, so signs are already shown by the time these fire).
-- Hunk ops live under <leader>g (git); <leader>h is harpoon, so it's avoided.
-- <leader>gs stays fugitive's status, so stage-hunk uses the capital <leader>gS.
vim.keymap.set("n", "]c", function()
	if vim.wo.diff then
		vim.cmd.normal({ "]c", bang = true })
	else
		require("gitsigns").nav_hunk("next")
	end
end, { desc = "Next [c]hange (git hunk)" })
vim.keymap.set("n", "[c", function()
	if vim.wo.diff then
		vim.cmd.normal({ "[c", bang = true })
	else
		require("gitsigns").nav_hunk("prev")
	end
end, { desc = "Previous [c]hange (git hunk)" })
vim.keymap.set("n", "<leader>gp", function()
	require("gitsigns").preview_hunk()
end, { desc = "[g]it [p]review hunk" })
vim.keymap.set("n", "<leader>gd", function()
	require("gitsigns").diffthis()
end, { desc = "[g]it [d]iff this" })
vim.keymap.set("n", "<leader>gb", function()
	require("gitsigns").blame_line({ full = true })
end, { desc = "[g]it [b]lame line" })
vim.keymap.set("n", "<leader>gS", function()
	require("gitsigns").stage_hunk()
end, { desc = "[g]it [S]tage hunk (toggle)" })
vim.keymap.set("n", "<leader>gr", function()
	require("gitsigns").reset_hunk()
end, { desc = "[g]it [r]eset hunk" })
vim.keymap.set("x", "<leader>gS", function()
	require("gitsigns").stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
end, { desc = "[g]it [S]tage selected lines" })
vim.keymap.set("x", "<leader>gr", function()
	require("gitsigns").reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
end, { desc = "[g]it [r]eset selected lines" })
vim.keymap.set("n", "<leader>tb", function()
	require("gitsigns").toggle_current_line_blame()
end, { desc = "[t]oggle git line [b]lame" })
vim.keymap.set({ "o", "x" }, "ih", function()
	require("gitsigns").select_hunk()
end, { desc = "[i]n [h]unk (git text object)" })
