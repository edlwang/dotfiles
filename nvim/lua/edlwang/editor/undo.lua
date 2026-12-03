vim.opt.swapfile = false
-- Neovim doesn't create undodir itself, so undofile silently no-ops on a fresh
-- machine unless we create it first.
vim.fn.mkdir(vim.fn.expand("~/.vim/undodir"), "p")
vim.opt.undodir = vim.fn.expand("~/.vim/undodir")
vim.opt.undofile = true
