---
name: herdr
description: Work with other terminals and agents under Herdr (`$HC_TERMINAL_ID` is set) through `hc`. Use when asked to message, read, wait on, start or find another terminal or agent, including one named by its space and tab ("the agent in dotfiles / migrate-to-hc") instead of its address (t100).
---

# Herdr

Herdr's terminals and agents run in herdr-core, driven with `hc`. The old
`herdr` CLI is gone. Your own address is `$HC_TERMINAL_ID`.

1. Run `hc --skill` once per session before using `hc`: it is the manual for
   the installed version. Run `herdr-app --skill` before changing the window
   (spaces, tabs, panes).
2. Herdr labels every terminal with `where`: its space and tab, such as
   `dotfiles / migrate-to-hc`. When someone names a terminal that way, find
   its address with this skill's `scripts/hc-where`:

   ```sh
   scripts/hc-where 'dotfiles / migrate-to-hc'   # -> t100
   scripts/hc-where 'dotfiles / migrate'         # words from the space and tab also match
   scripts/hc-where --all openshell              # every match: address, where, program
   ```

   It prints one address, preferring an exact match and agents over shells;
   it exits 2 and lists the candidates when several match equally. Then ask
   which one rather than guess.
3. When you tell the user about a terminal, give its `where` with the
   address, such as `t100 (dotfiles / migrate-to-hc)`; `hc ls` shows both.
