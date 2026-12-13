# Global agent instructions

Shared by OpenCode, Claude Code, Codex and Pi (linked in `nix/modules/agents/default.nix`).

## Terminal multiplexer

You may be running inside an app that manages terminals and agents. Check the
environment to see which one before starting, reading or messaging other
terminals or agents, and use only that one's CLI:

- `$HC_TERMINAL_ID` set: Herdr. Use `hc` (herdr-core); your address is
  `$HC_TERMINAL_ID`. Load the `herdr` skill (`~/dotfiles/skills/herdr`) when
  a terminal is named by its space and tab instead of its address. Run
  `hc --skill` before using `hc`, and `herdr-app --skill` before changing the
  window (spaces, tabs, panes). The old
  `herdr` CLI, `HERDR_ENV` and Herdr's old skills are gone; don't look for them.
  Herdr shows a space's branch and PR from the folder the space was opened in,
  so don't move a session to another worktree (OpenCode's worktree switching
  included). For work on another branch, open a new space in its worktree
  (`herdr-app do space.new` with `folder`, `argv` and `"focus": false`) or ask
  the user.
- `$REX_BLOCK` set: Rex. Load the `rex` skill before using `rex`; your pane is
  `$REX_BLOCK`.
- Neither: no multiplexer. Run helpers as plain background processes.
