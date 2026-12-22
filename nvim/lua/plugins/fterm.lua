local fterm = require("FTerm")

local M = {}

-- shared float styling (like fzf-lua consistency layer)
local float_opts = {
  border = "rounded",
  blend = 0,
  width = 0.85,
  height = 0.8,
}

-- MAIN SHELL
M.shell = fterm:new(vim.tbl_extend("force", {
  ft = "fterm_shell",
  cmd = vim.o.shell,
}, float_opts))

-- HTOP
M.htop = fterm:new(vim.tbl_extend("force", {
  ft = "fterm_htop",
  cmd = "htop",
}, float_opts))

-- LAZYGIT (optional example of scaling pattern)
M.lazygit = fterm:new(vim.tbl_extend("force", {
  ft = "fterm_lazygit",
  cmd = "lazygit",
}, float_opts))

-- FORCE CLEAN APPEARANCE (this is the key part)
vim.api.nvim_create_autocmd("WinEnter", {
  callback = function()
    if vim.bo.filetype:match("^fterm_") then
      vim.wo.winblend = 0
      vim.wo.winhighlight = "Normal:Normal,FloatBorder:FloatBorder"
    end
  end,
})

return M
