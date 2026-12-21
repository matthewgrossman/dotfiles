-- minimal neovim config for agentic coding
-- Requires: nvim 0.12+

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
vim.schedule(function()
  vim.opt.clipboard = 'unnamedplus'
end)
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

-- Clear search highlight on Esc
vim.keymap.set('n', '<C-[>', function()
  vim.cmd('nohlsearch')
end)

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

-- Split navigation (works from normal and terminal mode)
vim.keymap.set({ 'n', 't' }, '<C-h>', '<C-\\><C-n><C-w><C-h>', { desc = 'Move focus to the left window' })
vim.keymap.set({ 'n', 't' }, '<C-l>', '<C-\\><C-n><C-w><C-l>', { desc = 'Move focus to the right window' })
vim.keymap.set({ 'n', 't' }, '<C-j>', '<C-\\><C-n><C-w><C-j>', { desc = 'Move focus to the lower window' })
vim.keymap.set({ 'n', 't' }, '<C-k>', '<C-\\><C-n><C-w><C-k>', { desc = 'Move focus to the upper window' })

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

-- Repeat / macro
vim.keymap.set('v', '.', ':normal .<CR>')
vim.keymap.set('v', 'Q', ':normal @q<CR>')
vim.keymap.set('n', 'Q', '@q')

-- Word wrap navigation
vim.keymap.set({ 'n', 'v' }, 'k', "v:count == 0 ? 'gk' : 'k'", { expr = true, silent = true })
vim.keymap.set({ 'n', 'v' }, 'j', "v:count == 0 ? 'gj' : 'j'", { expr = true, silent = true })

-- Line navigation
vim.keymap.set({ 'n', 'v' }, 'H', '^')
vim.keymap.set({ 'n', 'v' }, 'L', '$')

-- Match pair
vim.keymap.set('n', 'mm', '%')

-- Incremental syntax selection (built into Neovim 0.12; parsers supplied by Arborist)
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
vim.keymap.set('n', '<leader>c', ":let @+ = expand('%')<CR>", { silent = true })
vim.keymap.set('n', '<leader>C', ":let @+ = expand('%:p')<CR>", { silent = true })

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

-- Search and replace from last search
vim.keymap.set('n', '<leader>/', function()
  local search_pattern = vim.fn.getreg('/')
  search_pattern = search_pattern:gsub('\\<', ''):gsub('\\>', ''):gsub('\\V', '')
  local cmd = ':%s//' .. search_pattern .. '/g' .. '<left><left>'
  local escaped = vim.api.nvim_replace_termcodes(cmd, true, true, true)
  vim.api.nvim_feedkeys(escaped, 'n', false)
end, { silent = true })

-- Neovim remote (needed until --remote-wait lands in nvim)
vim.env.EDITOR = "nvr -cc split --remote-wait +'set bufhidden=wipe'"
vim.env.VISUAL = "nvr -cc split --remote-wait +'set bufhidden=wipe'"

-- [[ Terminal keymaps ]]
vim.api.nvim_create_autocmd('TermOpen', {
  desc = 'Set terminal keymaps',
  group = vim.api.nvim_create_augroup('terminal-keymaps', { clear = true }),
  callback = function(ev)
    local opts = { buffer = ev.buf }
    vim.keymap.set('t', '<M-[>', [[<C-\><C-n>]], opts)
    vim.keymap.set('t', '<S-CR>', '<C-v><C-j>', opts)
    vim.wo[vim.fn.bufwinid(ev.buf)].foldmethod = 'manual'
  end,
})

-- [[ Autocommands ]]
vim.api.nvim_create_autocmd('TextYankPost', {
  desc = 'Highlight when yanking text',
  group = vim.api.nvim_create_augroup('highlight-yank', { clear = true }),
  callback = function()
    vim.hl.hl_op()
  end,
})

-- [[ Plugins ]]
-- use() collects specs and deferred configs; pack_install() batches the
-- download then runs all configs once plugins are on the runtimepath.
local _pack_specs = {}
local _pack_configs = {}
local function use(spec, config)
  -- spec can be a URL string or a table like { src = '...', version = '...' }
  table.insert(_pack_specs, spec)
  if config then table.insert(_pack_configs, config) end
end

use('https://github.com/tpope/vim-sleuth')
use('https://github.com/tpope/vim-repeat')
use('https://github.com/tpope/vim-unimpaired')
use('https://github.com/tpope/vim-rsi')

use('https://github.com/folke/snacks.nvim', function()
  local snacks = require('snacks')

  snacks.setup({
    picker = { enabled = true },
    terminal = {
      win = { style = 'terminal', position = 'bottom', height = 0.3 },
    },
  })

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

  -- Cycle through terminals
  vim.keymap.set({ 'n', 't' }, '<C-S-]>', function()
    local current = vim.api.nvim_get_current_buf()
    for i, t in ipairs(terms) do
      if t.buf == current then
        local next = terms[(i % #terms) + 1]
        vim.api.nvim_set_current_buf(next.buf)
        return
      end
    end
    -- Not in a terminal, focus the first one
    terms[1]:focus()
  end, { desc = 'Next terminal' })
end)

use('https://github.com/arborist-ts/arborist.nvim', function()
  require('arborist').setup({ prefer_wasm = false })
end)

use('https://github.com/matthewgrossman/tree-swap.nvim', function()
  vim.keymap.set({ 'n', 'x' }, ']a', require('tree_swap').swap_next)
  vim.keymap.set({ 'n', 'x' }, '[a', require('tree_swap').swap_previous)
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

-- review.nvim uses nui.nvim for its comment editor and picker popups.
use('https://github.com/MunifTanjim/nui.nvim')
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

  -- Start readonly for i/d/e comment actions; R toggles edit mode.
  -- These mappings select a review scope or add a standalone note.
  vim.keymap.set('n', '<leader>rr', '<cmd>Review<CR>', { desc = 'Review working tree' })
  vim.keymap.set('n', '<leader>rc', '<cmd>Review commits<CR>', { desc = 'Review commits' })
  vim.keymap.set('n', '<leader>rb', '<cmd>Review branch<CR>', { desc = 'Review branch' })
  vim.keymap.set('n', '<leader>rm', '<cmd>CodeDiffPR<CR>', { desc = 'Review working tree against PR base' })
  vim.keymap.set({ 'n', 'x' }, '<leader>rn', ':Review note<CR>', { desc = 'Add review note' })

  -- Send every comment to the agent in this herdr-app tab, then archive them so
  -- the next round starts empty (review.nvim keeps archives for 30 days).
  local function send_review()
    local review = require('review')
    if review.count() == 0 then
      vim.notify('No review comments to send', vim.log.levels.INFO)
      return
    end
    local markdown = require('review.export').generate_markdown()
    local me = vim.env.HC_TERMINAL_ID or ''
    if me == '' then
      vim.fn.setreg('+', markdown)
      vim.notify('Not in herdr-app: review copied to the clipboard', vim.log.levels.INFO)
      return
    end
    local ls = vim.system({ 'herdr-app', 'ls' }, { text = true }):wait()
    local agent
    for _, space in ipairs(ls.code == 0 and vim.json.decode(ls.stdout).spaces or {}) do
      for _, tab in ipairs(space.tabs) do
        local mine = vim.iter(tab.terminals):any(function(t) return t.terminal == me end)
        if mine then
          for _, t in ipairs(tab.terminals) do
            if t.terminal ~= me and t.app ~= vim.NIL and t.app then agent = agent or t.terminal end
          end
        end
      end
    end
    if not agent then
      vim.fn.setreg('+', markdown)
      vim.notify('No agent in this tab: review copied to the clipboard', vim.log.levels.WARN)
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
  require('neogit').setup({
    integrations = { codediff = true, snacks = true },
    diff_viewer = 'codediff',
  })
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

-- [[ LSP ]]
-- lspconfig provides lsp/*.lua configs; custom overrides in our lsp/ dir.
-- Servers installed via brew: ruff, ty, lua-language-server, gopls, rust-analyzer, etc.
use('https://github.com/neovim/nvim-lspconfig', function()
  vim.lsp.config('ty', {
    root_dir = function(bufnr, on_dir)
      local fname = vim.api.nvim_buf_get_name(bufnr)
      local root = vim.fs.root(fname, { 'pyproject.toml', 'ty.toml' }) or vim.fs.root(fname, '.git')
      if root then on_dir(root) end
    end,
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

    client.server_capabilities.semanticTokensProvider = nil

    vim.keymap.set('n', 'gf', function()
      vim.lsp.buf.code_action({
        context = { only = { 'source.organizeImports' } },
        apply = true,
      })
      vim.lsp.buf.format({ async = true })
    end, { buffer = ev.buf, desc = 'Organize imports + format buffer' })

    if client:supports_method(vim.lsp.protocol.Methods.textDocument_inlayHint) then
      vim.keymap.set('n', '<leader>th', function()
        vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = ev.buf }))
      end, { buffer = ev.buf, desc = 'Toggle inlay hints' })
    end
  end,
})

use({ src = 'https://github.com/saghen/blink.cmp', version = vim.version.range('1.*') }, function()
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
    sources = {
      default = { 'lsp', 'path', 'snippets', 'buffer' },
    },
    fuzzy = { implementation = 'prefer_rust_with_warning' },
  })
end)

use('https://github.com/rebelot/kanagawa.nvim', function()
  require('kanagawa').setup({
    dimInactive = true,
    terminalColors = true,
  })
  vim.cmd.colorscheme('kanagawa')
end)

use('https://github.com/echasnovski/mini.nvim', function()
  require('mini.icons').setup()

  require('mini.ai').setup({ n_lines = 500 })
  vim.keymap.set('x', 'il', 'g_o^')
  vim.keymap.set('o', 'il', ':normal vil<CR>')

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

-- Install all plugins (parallel), then run configs
vim.pack.add(_pack_specs)
for _, config in ipairs(_pack_configs) do
  config()
end

if (vim.env.HC_TERMINAL_ID or '') ~= '' then
  require('vendor.vim_herdr_navigation')
elseif (vim.env.REX_SESSION or '') ~= '' then
  require('vim_rex_navigation')
end

-- vim: ts=2 ss=2 sw=2 et
