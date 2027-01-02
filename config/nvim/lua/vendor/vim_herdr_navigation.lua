-- Vendored from paulbkim-dev/vim-herdr-navigation at commit 79679dacc791.
--
-- Seamless <C-h/j/k/l> navigation between Neovim splits and Herdr panes: move
-- between Neovim splits, and at a split edge hand off to Herdr so focus crosses
-- into the neighbouring Herdr pane. When not inside Herdr it falls back to tmux
-- (if any) or plain wincmd, so a tmux setup keeps working.

local terminal = vim.env.HC_TERMINAL_ID or ''
local desktop = vim.fn.executable('herdr-app') == 1
local remote = terminal ~= '' and not desktop and not vim.env.TMUX and vim.fn.executable('hc') == 1
if remote then
  vim.api.nvim_create_autocmd('VimLeavePre', {
    callback = function()
      vim.system({ 'hc', 'label', terminal, 'vimnav=' }):wait(500)
    end,
  })
end

local function nav(wincmd, dir)
  local prev = vim.api.nvim_get_current_win()
  vim.cmd('wincmd ' .. wincmd)
  if vim.api.nvim_get_current_win() ~= prev then
    return
  end

  if terminal ~= '' and desktop then
    vim.system({ 'herdr-app', 'do', 'pane.go', '--direction', dir })
  elseif remote then
    -- Signal an actual edge, never a predicted layout. Distinguish repeated
    -- presses in the same direction even when the previous label is still set.
    local edge = 'vimnav=' .. dir .. ':' .. vim.uv.hrtime()
    vim.system({ 'hc', 'label', terminal, edge }, { timeout = 1000 }, vim.schedule_wrap(function(result)
      if result.code ~= 0 then
        vim.notify('Herdr navigation failed: ' .. (result.stderr or 'hc label'), vim.log.levels.WARN)
      end
    end))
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
