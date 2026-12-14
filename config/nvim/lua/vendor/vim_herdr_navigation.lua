-- Vendored from paulbkim-dev/vim-herdr-navigation at commit 79679dacc791.
--
-- Seamless <C-h/j/k/l> navigation between Neovim splits and Herdr panes: move
-- between Neovim splits, and at a split edge hand off to Herdr so focus crosses
-- into the neighbouring Herdr pane. When not inside Herdr it falls back to tmux
-- (if any) or plain wincmd, so a tmux setup keeps working.

local function nav(wincmd, dir)
  local prev = vim.api.nvim_get_current_win()
  vim.cmd('wincmd ' .. wincmd)
  if vim.api.nvim_get_current_win() ~= prev then
    return
  end

  -- Remote Herdr terminals have an ID even when only the desktop has herdr-app.
  if (vim.env.HC_TERMINAL_ID or '') ~= '' and vim.fn.executable('herdr-app') == 1 then
    vim.system({ 'herdr-app', 'do', 'pane.go', '--direction', dir })
  elseif vim.env.TMUX and vim.env.TMUX ~= '' then
    local tmux = { left = 'Left', down = 'Down', up = 'Up', right = 'Right' }
    pcall(vim.cmd, 'TmuxNavigate' .. tmux[dir])
  end
end

local function map(lhs, wincmd, dir, desc)
  vim.keymap.set('n', lhs, function()
    nav(wincmd, dir)
  end, { silent = true, noremap = true, desc = desc })
end

map('<C-h>', 'h', 'left', 'Navigate left (vim/herdr)')
map('<C-j>', 'j', 'down', 'Navigate down (vim/herdr)')
map('<C-k>', 'k', 'up', 'Navigate up (vim/herdr)')
map('<C-l>', 'l', 'right', 'Navigate right (vim/herdr)')
