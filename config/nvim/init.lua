-- minimal neovim config for agentic coding
-- Requires: nvim 0.13+

vim.loader.enable()

vim.g.mapleader = ' '
vim.g.maplocalleader = ' '

-- [[ Options ]]
vim.opt.number = true
if vim.fn.has('linux') == 1 and not vim.env.DISPLAY and not vim.env.WAYLAND_DISPLAY then
  local osc52 = require('vim.ui.clipboard.osc52')
  local function paste()
    return { vim.split(vim.fn.getreg(''), '\n'), vim.fn.getregtype('') }
  end
  vim.g.clipboard = {
    name = 'OSC 52',
    copy = { ['+'] = osc52.copy('+'), ['*'] = osc52.copy('*') },
    paste = { ['+'] = paste, ['*'] = paste },
  }
end
vim.opt.clipboard = 'unnamedplus'
vim.opt.breakindent = true
vim.opt.expandtab = true
vim.opt.shiftwidth = 2
vim.opt.tabstop = 4
vim.opt.undofile = true
vim.opt.backupdir = vim.fn.stdpath('state') .. '/backup'
vim.opt.ignorecase = true
vim.opt.smartcase = true
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.list = true
vim.opt.listchars = { tab = '» ', trail = '·', nbsp = '␣' }
vim.opt.signcolumn = 'yes'
vim.opt.cursorline = true
vim.opt.scrolloff = 10
vim.opt.diffopt:append({ 'algorithm:patience' })
vim.opt.winbar = ' %f'
vim.opt.laststatus = 3

-- [[ Keymaps ]]

if vim.fn.maparg('<Esc>', 'n') == '' then
  vim.keymap.set('n', '<Esc>', vim.fn.maparg('<C-l>', 'n'), { desc = 'Clear search and multicursors' })
end

-- Diagnostics
vim.diagnostic.config({
  virtual_text = true,
  jump = {
    on_jump = function(diagnostic, bufnr)
      if diagnostic then
        vim.diagnostic.open_float({ bufnr = bufnr, scope = 'cursor', focus = false })
      end
    end,
  },
})
vim.keymap.set('n', '<leader>d', vim.diagnostic.setqflist, { desc = 'Open diagnostic quickfix list' })
vim.keymap.set('n', '<leader>td', function()
  vim.diagnostic.enable(not vim.diagnostic.is_enabled())
end, { desc = 'Toggle diagnostics' })

-- Save
vim.keymap.set('n', '<C-s>', ':w<CR>')
vim.keymap.set('v', '<C-s>', '<esc>:w<CR>gv')

-- Copy a file location for sharing with agents
vim.keymap.set({ 'n', 'x' }, 'gy', function()
  local file = vim.fn.expand('%')
  local first = vim.fn.line('v')
  local last = vim.fn.line('.')

  if first > last then
    first, last = last, first
  end

  local location = first == last
      and ('%s:%d'):format(file, first)
      or ('%s:%d-%d'):format(file, first, last)

  vim.fn.setreg('+', location)
  vim.api.nvim_feedkeys(vim.keycode('<Esc>'), 'nx', false)
end, { desc = 'Copy file location' })

-- Repeat on each selected line.
vim.keymap.set('v', '.', ':normal .<CR>')

-- Word wrap navigation
vim.keymap.set({ 'n', 'v' }, 'k', "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
vim.keymap.set({ 'n', 'v' }, 'j', "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })

-- Line navigation
vim.keymap.set({ 'n', 'v' }, 'H', '^')
vim.keymap.set({ 'n', 'v' }, 'L', '$')

-- Match pair
vim.keymap.set('n', 'mm', '%')

-- Incremental syntax selection (parsers supplied by Arborist)
vim.keymap.set({ 'n', 'x' }, '<CR>', function()
  vim.treesitter.select('parent', vim.v.count1)
end, { desc = 'Select / expand syntax node' })
vim.keymap.set('x', '<S-CR>', function()
  vim.treesitter.select('child', vim.v.count1)
end, { desc = 'Shrink syntax node selection' })

-- macOS word deletion
vim.keymap.set('i', '<A-BS>', '<C-W>')

-- Zoom split
vim.keymap.set('n', '<C-w>z', ':tab split<CR>')

-- Highlight pasted text
vim.keymap.set('n', 'gp', '`[v`]')

-- Copy file path
vim.keymap.set('n', '<leader>c', ":let @+ = expand('%')<CR>", { silent = true, desc = 'Copy file path' })
vim.keymap.set('n', '<leader>C', ":let @+ = expand('%:p')<CR>", { silent = true, desc = 'Copy absolute file path' })

-- Open parent folder in the system file manager (Finder / xdg-open)
-- On macOS, reveal the file itself so Finder highlights it
local function open_parent()
  local file = vim.fn.expand('%:p')
  if vim.fn.has('mac') == 1 and vim.uv.fs_stat(file) then
    vim.system({ 'open', '-R', file })
  else
    vim.ui.open(vim.fn.expand('%:p:h'))
  end
end
vim.keymap.set('n', '<leader>O', open_parent, { desc = 'Open parent folder externally' })
vim.api.nvim_create_user_command('Finder', open_parent, { desc = 'Open parent folder externally' })

-- Yank register paste
vim.keymap.set({ 'n', 'v' }, 'X', '"0p')

-- [[ Autocommands ]]
vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking text',
  group = vim.api.nvim_create_augroup('highlight-yank', { clear = true }),
  callback = function()
    vim.hl.hl_op()
  end,
})

-- [[ Plugins ]]
-- Batch installation, then run configs in declaration order.
local specs, configs = {}, {}
local function use(spec, config)
  table.insert(specs, spec)
  if config then table.insert(configs, config) end
end

use('https://github.com/tpope/vim-sleuth')
use('https://github.com/tpope/vim-repeat')
use('https://github.com/tpope/vim-unimpaired')
use('https://github.com/tpope/vim-rsi')

use('https://github.com/folke/snacks.nvim', function()
  local snacks = require('snacks')

  snacks.setup({ picker = { enabled = true } })

  vim.keymap.set('n', '<C-p>', function()
    snacks.picker.smart({ hidden = true, multi = { 'files' } })
  end)
  vim.keymap.set('n', '<leader>sf', function() snacks.picker.files() end, { desc = 'Search files' })
  vim.keymap.set('n', '<leader>sg', function() snacks.picker.grep() end, { desc = 'Search grep' })
  vim.keymap.set({ 'n', 'x' }, '<leader>sw', function()
    snacks.picker.grep_word()
  end, { desc = 'Search selection or word' })
  vim.keymap.set('n', '<leader>sh', function() snacks.picker.help() end, { desc = 'Search help' })
  vim.keymap.set('n', '<leader>sr', function() snacks.picker.resume() end, { desc = 'Search resume' })
  vim.keymap.set('n', '<leader><leader>', function() snacks.picker.buffers() end, { desc = 'Find buffers' })

  -- Open the current line or visual selection on the current Git branch
  vim.keymap.set({ 'n', 'x' }, '<leader>gh', function()
    snacks.gitbrowse({ what = 'file' })
  end, { desc = 'Open current lines on Git host' })
end)

use('https://github.com/arborist-ts/arborist.nvim', function()
  require('arborist').setup({ prefer_wasm = false })
end)

use('https://github.com/matthewgrossman/tree-swap.nvim', function()
  vim.keymap.set({ 'n', 'x' }, ']a', function() require('tree_swap').swap_next() end)
  vim.keymap.set({ 'n', 'x' }, '[a', function() require('tree_swap').swap_previous() end)
end)

use('https://github.com/esmuellert/codediff.nvim', function()
  require('codediff').setup({
    diff = {
      layout = 'inline',
      -- <Tab> / <S-Tab> past the last / first change of a file go on to the
      -- next / previous file, so one key walks the whole review.
      cycle_hunks_across_files = true,
    },
    explorer = {
      view_mode = 'tree',
    },
    keymaps = {
      view = {
        stage_hunk = 'gs',
        unstage_hunk = 'gu',
        next_hunk = '<Tab>',
        prev_hunk = '<S-Tab>',
      },
    },
  })
  vim.api.nvim_create_user_command('CodeDiffMain', function()
    local base = vim.fn.systemlist({ 'git', 'default-branch' })[1]
    if vim.v.shell_error ~= 0 or not base or base == '' then
      vim.notify('No default Git branch found', vim.log.levels.WARN)
      return
    end
    vim.cmd({ cmd = 'CodeDiff', args = { base .. '...' } })
  end, {
    desc = 'Review branch changes since diverging from the default branch',
  })
  vim.api.nvim_create_user_command('CodeDiffPR', function()
    local base = vim.fn.systemlist({ 'gh', 'pr', 'view', '--json', 'baseRefName', '--jq', '.baseRefName' })[1]
    if vim.v.shell_error ~= 0 or not base or base == '' then
      vim.cmd('CodeDiffMain')
      return
    end
    -- Use the remote-tracking base, not a potentially stale local branch.
    -- Three-dot mode keeps the real working tree on the green side.
    vim.cmd({ cmd = 'CodeDiff', args = { 'origin/' .. base .. '...' } })
  end, { desc = 'Review working tree against PR base (or default branch)' })
  vim.keymap.set('n', '<leader>gd', '<cmd>CodeDiff<CR>', { desc = 'Open CodeDiff' })
end)

use('https://github.com/MunifTanjim/nui.nvim') -- review.nvim popups
use('https://github.com/georgeguimaraes/review.nvim', function()
  -- <Tab> / <S-Tab> belong to codediff's next / previous change; ]f / [f
  -- still jump between files.
  require('review').setup({ keymaps = { next_file = false, prev_file = false } })
  -- Readonly is one global flag that R flips for the rest of the Neovim
  -- session. Reset it whenever a review opens so every review starts readonly
  -- (review.nvim applies it on CodeDiffOpen, after this runs).
  vim.api.nvim_create_autocmd('User', {
    group = vim.api.nvim_create_augroup('review-readonly', { clear = true }),
    pattern = 'CodeDiffOpen',
    callback = function() require('review.config').get().codediff.readonly = true end,
  })

  -- Review's FileSelect timer can fire before CodeDiff swaps in the new buffers.
  vim.api.nvim_create_autocmd('User', {
    group = vim.api.nvim_create_augroup('review-render', { clear = true }),
    pattern = 'CodeDiffRender',
    callback = function(ev)
      local tab = ev.data.tabpage
      if tab ~= vim.api.nvim_get_current_tabpage() or not vim.t[tab].review_active then return end
      require('review.hooks').on_file_changed(tab)
      require('review.keymaps').setup_keymaps(tab)
    end,
  })

  -- Start readonly for i/d/e comment actions; R toggles edit mode.
  -- These mappings select a review scope or add a standalone note.
  vim.keymap.set('n', '<leader>rr', '<cmd>Review<CR>', { desc = 'Review working tree' })
  vim.keymap.set('n', '<leader>rc', '<cmd>Review commits<CR>', { desc = 'Review commits' })
  vim.keymap.set('n', '<leader>rb', '<cmd>Review branch<CR>', { desc = 'Review branch' })
  -- This branch plus uncommitted work against the PR's base (origin/HEAD
  -- without a PR). It goes through :Review branch, not :CodeDiff, because
  -- review.nvim only puts its keys on tabs it opened itself.
  vim.api.nvim_create_user_command('ReviewPR', function()
    local branch = vim.fn.systemlist({ 'git', 'branch', '--show-current' })[1]
    if vim.v.shell_error ~= 0 or not branch or branch == '' then
      vim.notify('Not on a branch', vim.log.levels.WARN)
      return
    end
    local base = vim.fn.systemlist({ 'gh', 'pr', 'view', '--json', 'baseRefName', '--jq', '.baseRefName' })[1]
    local has_pr = vim.v.shell_error == 0 and base and base ~= ''
    -- Reopening from a review tab replaces it, so go to an open review
    -- first; running this again then refreshes it instead of adding a tab.
    for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
      if vim.t[tab].review_active then
        vim.api.nvim_set_current_tabpage(tab)
        break
      end
    end
    require('review').open_branch(branch, has_pr and ('origin/' .. base) or nil)
  end, { desc = 'Review this branch and uncommitted work against the PR base' })
  vim.keymap.set('n', '<leader>rm', '<cmd>ReviewPR<CR>', { desc = 'Review working tree against PR base' })
  vim.keymap.set({ 'n', 'x' }, '<leader>rn', ':Review note<CR>', { desc = 'Add review note' })

  local function herdr_json(cmd)
    if vim.fn.executable(cmd[1]) == 0 then return end
    local out = vim.system(cmd, { text = true }):wait(1000)
    if out.code ~= 0 then return end
    local ok, data = pcall(vim.json.decode, out.stdout)
    if ok and type(data) == 'table' then return data end
  end

  local function focused_tab(status)
    local layout = herdr_json({ 'herdr-app', 'ls' })
    for _, space in ipairs(layout and layout.spaces or {}) do
      if space.id == status.space then
        for _, tab in ipairs(space.tabs) do
          if tab.id == status.tab then return tab.terminals end
        end
      end
    end
  end

  -- With --remote-ui, HC_TERMINAL_ID belongs to the server's original pane.
  local function review_agent()
    local status = herdr_json({ 'herdr-app', 'status' })
    if not status or not status.focused_pane then return end
    local editor, agent
    for _, t in ipairs(focused_tab(status) or {}) do
      if t.pane == status.focused_pane then
        editor = t.terminal
      elseif t.app and t.app ~= vim.NIL then
        if agent then return end
        agent = t.terminal
      end
    end
    if not editor or not agent then return end

    -- Only send if the focused pane is running a UI attached to this server.
    local term = herdr_json({ 'hc', 'get', editor, '--json' })
    local pid = term and vim.tbl_get(term, 'foreground', 'pid')
    if type(pid) ~= 'number' then return end
    for _, ui in ipairs(vim.api.nvim_list_uis()) do
      local channel = vim.api.nvim_get_chan_info(ui.chan)
      if vim.tbl_get(channel, 'client', 'attributes', 'pid') == pid then return agent end
    end
  end

  -- Send every comment to the agent in this herdr-app tab, then archive them so
  -- the next round starts empty (review.nvim keeps archives for 30 days).
  local function send_review()
    local review = require('review')
    if review.count() == 0 then
      vim.notify('No review comments to send', vim.log.levels.INFO)
      return
    end
    local markdown = require('review.export').generate_markdown()
    local agent = review_agent()
    if not agent then
      vim.fn.setreg('+', markdown)
      vim.notify('Could not verify a single agent in the focused tab; review copied to the clipboard', vim.log.levels.WARN)
      return
    end
    review.clear()
    vim.notify('Sending review to ' .. agent, vim.log.levels.INFO)
    -- hc send waits until the agent can take a message; don't block Neovim.
    vim.system({ 'hc', 'send', agent, markdown }, {}, function(out)
      if out.code ~= 0 then
        vim.schedule(function()
          vim.fn.setreg('+', markdown)
          vim.notify('Send to ' .. agent .. ' failed; review copied to the clipboard', vim.log.levels.WARN)
        end)
      end
    end)
  end
  -- C in a review ("export to clipboard") sends instead; send_review still
  -- falls back to the clipboard outside herdr-app or without an agent.
  require('review.export').to_clipboard = send_review
  vim.api.nvim_create_user_command('ReviewSend', send_review, { desc = "Send review comments to this tab's agent" })
  vim.keymap.set('n', '<leader>rs', send_review, { desc = "Send review to this tab's agent" })
end)

use('https://github.com/NeogitOrg/neogit', function()
  -- :Neogit initializes on first use and detects CodeDiff and Snacks.
  vim.keymap.set('n', '<leader>gg', '<cmd>Neogit<CR>', { desc = 'Open Neogit' })
end)

use('https://github.com/stevearc/oil.nvim', function()
  require('oil').setup({
    view_options = { show_hidden = true },
    keymaps = {
      ['<C-h>'] = false,
      ['<C-l>'] = false,
      ['<C-s>'] = false,
      ['<C-r>'] = 'actions.refresh',
      ['<C-\\>'] = { 'actions.select', opts = { vertical = true }, desc = 'Open in vertical split' },
      ['<C-_>'] = { 'actions.select', opts = { horizontal = true }, desc = 'Open in horizontal split' },
    },
    git = {
      add = function(_) return true end,
      mv = function(_, _) return true end,
      rm = function(_) return true end,
    },
  })
  vim.keymap.set('n', '-', '<cmd>Oil<CR>')
  vim.keymap.set('n', '<leader>o', '<cmd>Oil --float<CR>', { desc = 'Open Oil popup' })
end)

use('https://github.com/neovim/nvim-lspconfig', function()
  vim.lsp.semantic_tokens.enable(false)
  vim.lsp.config('ty', {
    root_markers = { { 'pyproject.toml', 'ty.toml' }, '.git' },
    workspace_required = true,
  })

  vim.lsp.config('lua_ls', {
    settings = {
      Lua = {
        diagnostics = { globals = { 'vim' } },
        workspace = { checkThirdParty = false },
      },
    },
  })

  vim.lsp.enable({ 'ruff', 'ty', 'lua_ls', 'gopls', 'rust_analyzer' })
end)

vim.api.nvim_create_autocmd('LspAttach', {
  group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
  callback = function(ev)
    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    if not client then return end

    vim.keymap.set('n', 'gf', function()
      vim.lsp.buf.code_action({
        context = { only = { 'source.organizeImports' } },
        apply = true,
      })
      vim.lsp.buf.format({ async = true })
    end, { buffer = ev.buf, desc = 'Organize imports + format buffer' })

    if client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint) then
      vim.keymap.set('n', '<leader>th', function()
        local filter = { bufnr = ev.buf }
        vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(filter), filter)
      end, { buffer = ev.buf, desc = 'Toggle inlay hints' })
    end
  end,
})

use({ src = 'https://github.com/saghen/blink.cmp', version = vim.version.range('1.*') }, function()
  vim.api.nvim_create_autocmd({ 'InsertEnter', 'CmdlineEnter' }, {
    once = true,
    callback = function()
      require('blink.cmp').setup({
        keymap = {
          preset = 'enter',
          ['<C-CR>'] = { 'select_and_accept' },
          ['<C-j>'] = { 'scroll_documentation_down', 'fallback' },
          ['<C-k>'] = { 'scroll_documentation_up', 'fallback' },
        },
        completion = {
          documentation = { auto_show = true, auto_show_delay_ms = 0 },
        },
        signature = { enabled = true },
      })
    end,
  })
end)

use('https://github.com/rebelot/kanagawa.nvim', function()
  require('kanagawa').setup({ dimInactive = true })
  vim.cmd.colorscheme('kanagawa')
end)

use('https://github.com/echasnovski/mini.nvim', function()
  require('mini.icons').setup()

  require('mini.clue').setup({
    triggers = { { mode = { 'n', 'x' }, keys = '<Leader>' } },
    window = { delay = 300 },
    clues = {
      { mode = { 'n', 'x' }, keys = '<Leader>g', desc = '+Git' },
      { mode = { 'n', 'x' }, keys = '<Leader>r', desc = '+Review' },
      { mode = { 'n', 'x' }, keys = '<Leader>s', desc = '+Search' },
      { mode = 'n', keys = '<Leader>t', desc = '+Toggle' },
    },
  })

  require('mini.surround').setup()

  local miniBufremove = require('mini.bufremove')
  miniBufremove.setup()
  vim.keymap.set('n', '<C-q>', miniBufremove.delete)

  local miniDiff = require('mini.diff')
  miniDiff.setup({
    mappings = {
      goto_prev = '[c',
      goto_next = ']c',
    },
  })
  vim.keymap.set('n', 'yog', miniDiff.toggle_overlay, { desc = 'Toggle Git diff overlay' })

  require('mini.statusline').setup()

  require('mini.tabline').setup()
end)

-- Registered after the colorscheme so markview derives its highlights from it.
use('https://github.com/OXY2DEV/markview.nvim', function()
  require('markview').setup({
    preview = { icon_provider = 'mini' },
  })
  vim.keymap.set('n', '<leader>tm', '<cmd>Markview toggle<CR>', { desc = 'Toggle markdown preview' })
end)

vim.pack.add(specs)
for _, config in ipairs(configs) do
  config()
end

if (vim.env.HC_TERMINAL_ID or '') ~= '' then
  require('vendor.vim_herdr_navigation')
elseif (vim.env.REX_SESSION or '') ~= '' then
  require('vim_rex_navigation')
else
  for _, dir in ipairs({ 'h', 'j', 'k', 'l' }) do
    vim.keymap.set('n', '<C-' .. dir .. '>', '<C-w>' .. dir)
  end
end

-- vim: ts=2 ss=2 sw=2 et
