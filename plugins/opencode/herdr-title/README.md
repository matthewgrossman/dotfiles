# Herdr session titles

One client-side OpenCode plugin: `tui.ts`. Inside the Herdr app it finds its
terminal (`$HC_TERMINAL_ID`) in `herdr-app ls` and updates the actual session
title to `project:worktree:tab`, also visible in the web UI. No launcher, shell
wrapper, custom RPC, or server plugin.

Enabled in `~/.config/opencode/cli.json`.
Loads automatically when OpenCode starts. Handles both new instances and `/new`.
Only root sessions created since this client started are named; resumed sessions,
forks, subagents, and non-Herdr clients are left alone.

The plugin waits for OpenCode's initial title, then replaces it once (avoiding an
in-flight AI title overwriting the Herdr name). It does not synchronize subsequent
tab renames or overwrite later manual session renames.

Project is the Git repository's name (the space's name outside Git); worktree
is the space's name in a linked worktree (its branch if the space has none), or
`main` for the main checkout. Example: `dotfiles:main:opencode-name`.

```sh
bun test plugins/opencode/herdr-title/tui.test.ts
```
