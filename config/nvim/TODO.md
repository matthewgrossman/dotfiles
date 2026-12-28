# nvim TODO

Tracking remaining work for the agentic nvim config.

## Syntax Highlighting / Colorscheme

- [x] Debug why Python files don't have syntax highlighting
  - Root cause: nvim 0.12 only bundles 7 parsers (c, lua, markdown, etc.) — no Python
  - Fixed: added arborist.nvim (auto-installs parsers on file open, `prefer_wasm = false`)
  - Added `tree-sitter-cli` to Brewfile for native compilation
- [x] Switched to kanagawa.nvim colorscheme
  - Full terminal palette (0-17), best dim/faint text differentiation
  - `dimInactive = true` for clear split delineation
  - `terminalColors = true` for proper terminal ANSI colors
- [ ] Verify parsers install correctly on first launch

## LSP

- [x] LSP setup — fully native 0.12, zero plugins
  - Astral suite: `ruff` (lint/format) + `ty` (type check/completions/hover/go-to-def)
  - `lua_ls` for editing this config
  - Server configs in `lsp/*.lua` files, enabled via `vim.lsp.enable()`
  - Servers installed via brew (added ruff, ty to Brewfile)
  - No lspconfig, no Mason
- [x] `gd` keymap (go to definition) — the only LSP keymap not built-in
- [x] Built-in completion via `vim.lsp.completion.enable()` on LspAttach
- [ ] Add more LSP servers as needed (gopls, rust_analyzer, etc.) — just add `lsp/*.lua` + brew install
- [ ] Decide: Mason vs brew-managed servers
  - Currently: servers installed manually via brew, tracked in Brewfile
  - **Pro Mason**: auto-installs servers from within nvim, no brew dependency, works on Linux too
  - **Pro brew**: simpler, no extra plugin, already have a Brewfile, one fewer abstraction layer
  - **Hybrid**: use Mason only as a fallback for servers not in brew?
  - Note: mason-lspconfig bridges Mason ↔ lspconfig but adds another plugin

## Diagnostics

- [x] `<leader>td` to toggle diagnostics on/off when they're noisy
- [x] Can't see diagnostic messages — fixed
  - Default `virtual_text` is actually `false`, not `true` (earlier research was wrong)
  - Added `vim.diagnostic.config({ virtual_text = true, jump = { float = true } })`
  - Now: inline text at end of line + float popup when jumping with `[d`/`]d`
  - Also: `<C-W>d` is built-in to open diagnostic float at cursor

## Autocomplete

- [x] Using blink.cmp — fuzzy matching, LSP + buffer + path + snippets, signature help
  - Pinned to v1.* for stability
  - `enter` preset, initialized on first Insert or command-line entry

## Plugin Management

- [x] Use `:packupdate` for updates, `:checkhealth vim.pack` to find inactive plugins, and `:packdel {name}` to remove them.
- [ ] Compare startup with `nvim --startuptime /path/to/log` on an empty buffer, a source file, and `+Review`.
  - Neogit and tree-swap load on first use. Review restores notes on ordinary files, so test that before deferring its setup.

### Plugins to revisit on Neovim 0.13

- [ ] Try a week without `vim-unimpaired` and `vim-repeat` together.
  - Neovim provides `[b`/`]b`, `[q`/`]q`, `[l`/`]l`, and `[<Space>`/`]<Space>`. Tree-swap owns `[a`/`]a`.
  - Check whether you miss `[e`/`]e` to move lines, `yo` toggles, or encoding operators. Unimpaired uses `repeat#set` for dot-repeat on some of these actions.
- [ ] Compare `vim-sleuth` with built-in EditorConfig. Check indentation in subprojects and files without `.editorconfig`, where Sleuth infers settings from file contents.
- [ ] Try `vim.lsp.completion.enable()` with `autotrigger = true` in a Python project. Compare Blink's buffer words, paths, snippets, signature help, and command-line completion.
- [ ] Check whether `<C-q>` needs to preserve the split layout. `:bdelete` can close windows; `mini.bufremove` keeps them. Dropping this module would still leave the other Mini modules installed.

## Picker / Search

- [x] Use Snacks Picker instead of mini.pick
  - `<C-p>` / `<leader>sf` search files
  - `<leader>sg` searches repository contents
  - `<leader>sw` searches for the word under the cursor or the visual selection
  - `<leader>sh` searches help, `<leader>sr` resumes the last picker, and `<leader><leader>` finds buffers
  - Neogit also uses Snacks Picker for selections

## Python Environment

- [x] Get LSP servers working with the local uv `.venv`
  - Tested: both ruff and ty auto-discover `.venv` — no config needed
  - All third-party imports (fastapi, etc.) resolve without errors
- [ ] ty doesn't find local project imports in `src/` layout monorepos
  - ty CLI works from sub-project dir (`ty check` passes), but LSP completions don't offer local imports
  - `root_dir` correctly finds nearest `pyproject.toml` (sub-package level)
  - ty auto-detects `src/` as source root (no `__init__.py` in `src/`)
  - 0 diagnostics on existing imports, but new completions don't suggest local symbols
  - Removed `configurationFile` override (was making it worse)
  - Relevant issues: astral-sh/ty#2633, #819, #1653
  - May be a ty LSP completion limitation vs CLI check working

## Keymaps

- [x] `<Esc>` in normal mode should run `:noh` (clear search highlight)
  - `<C-[>` is Esc in terminals — added back from old config
- [x] Blink.cmp keybinds — switched to `enter` preset + `<C-CR>` to accept
  - Enter to accept, Esc to dismiss, C-n/C-p to navigate
- [x] Insert-mode indent/dedent — `<C-t>` indent (built-in), `<C-S-t>` dedent (added)
- [x] Auto-indent after colon — arborist.nvim sets treesitter indentexpr automatically
  - Verify it works in practice (should be working already)
- [x] `gf` to format buffer via LSP (`vim.lsp.buf.format()`)
  - Overrides built-in `gf` (go to file), but matches old config
- [x] Use native Tree-sitter selection (`<CR>` / `<S-CR>` or Visual `an` / `in`) and native `il` / `al` for line contents and the whole buffer.
- [x] Use vim-rsi for Readline / Emacs-style bindings in insert + cmdline mode
  - Replaces the inlined C-a, C-b, C-d, C-e, C-f, and C-S-t mappings
  - Preserves important built-in Vim behavior such as insert-mode C-n/C-p completion
  - Handles context-sensitive behavior and terminal-safe Meta mappings

## Git

- [x] Add `<leader>gh` to open the current line or visual range on the Git host
  - Uses Snacks.gitbrowse with the current file, line or visual range, and Git branch
  - Supports GitHub, GitLab, Bitbucket, and SourceHut remotes
- [x] Add a Neogit action that runs `git pr`
  - Press `P` in Neogit's Push popup to push and open a GitHub PR or GitLab MR
- [x] Use mini.diff + Neogit + CodeDiff as the Git stack
  - mini.diff owns lightweight indicators, hunk actions, and the existing-buffer overlay
  - Neogit owns repository status and Git operations
  - CodeDiff owns dedicated repository/file review views
- [x] Keep mini.diff for buffer-level diff indicators and hunk operations
  - `[c` / `]c` navigate previous/next hunks; `[H` / `]H` jump to first/last
  - `yog` toggles the persistent inline overlay with added, deleted, and character-level changes
  - `ghgh` stages the hunk under the cursor; `gHgh` resets it
  - Compares the working buffer against the Git index, so staged changes disappear from its view
  - Can stage but cannot unstage hunks; use Neogit to inspect or unstage the index
  - With line numbers enabled, the default view highlights line numbers rather than sign-column glyphs
  - Uses mini.diff's own histogram/indent-heuristic/linematch defaults; global `diffopt` does not control it
- [x] Add Neogit for repository status and Git operations
  - `<leader>gg` / `:Neogit` opens staged, unstaged, untracked, and conflicted sections
  - Stage with `s`, unstage with `u`, and discard with `x`
  - Uses Snacks Picker for selections and CodeDiff as its supported external diff viewer
- [x] Add CodeDiff for standalone diff and repository review
  - `<leader>gd` / `:CodeDiff` opens its Git status explorer
  - `:CodeDiffMain` reviews committed branch changes with `main...HEAD`, excluding working-tree changes
  - Supports arbitrary file/directory comparisons, inline and side-by-side layouts, history, staging, and conflicts
  - Always opens a dedicated tab; CodeDiff's "inline" mode means unified layout inside that tab
- [x] Do not add Gitsigns, Fugitive, or Diffview alongside the selected stack
  - Gitsigns overlaps mini.diff; reconsider only for buffer-level unstaging, blame, or dedicated gutter signs
  - Fugitive provides native Git-object diff buffers, but overlaps Neogit's repository workflow
  - Diffview delegates native diff windows but is unnecessary when Neogit uses CodeDiff
- [x] Keep the original global `diffopt` customization (`algorithm:patience`)
  - It affects only native diff mode, not mini.diff or CodeDiff
- [ ] Local review comments for feeding structured feedback back to coding agents
  - `review.nvim` integrates with codediff.nvim and exports AI-ready Markdown
  - Other options persist agent-readable files directly (agent-review.nvim, wishes.nvim, local-review.nvim)

## Open Questions

- Should we add a formatter (conform.nvim) or rely on LSP formatting (ruff)?
