# Herdr todo

## inbox
things that a human has said they want, and we need to refine
- some form of tree setting in the sidebar, so I can do arbitrary nesting of the worktrees

## end-inbox

Changes we want in our Herdr setup, workarounds to revisit, and upstream items
to watch. Add an item whenever we notice something we'd like to change, even if
we're not doing it yet; remove it (or move it to Done) once it's settled.

When asked to "check on Herdr", an agent should go through this file: look at
the upstream items, report what changed, rerun the after-update checks, and
propose follow-ups. The app's own docs are `~/.config/herdr-app/AGENTS.md`
(rewritten every release), `herdr-app --skill` and `hc --skill`.

We moved from the old stack (`herdr` TUI + herdr-gpui) to the Herdr app
(`dev.herdr.app` + `hc`/herdr-core) in December 2026.

## After every Herdr update

- **Our copied sidebar and layout** (see "Attention dot" below) don't get
  upstream changes. Compare `cloned_from.version` in
  `config/herdr-app/layouts/my-main.json` and
  `config/herdr-app/mods/my-sheet-side/mod.json` with the installed version. If
  the shipped `main` layout or `sheet-side` mod changed, redo the copy (below)
  and reapply our changes.
- **`keys.json` doesn't pick up new default shortcuts**, because we've edited
  it. Diff it against the shipped `defaults/keys.macos.json` for the installed
  tag in herdrdev/herdr-app and add anything new. See "keys.json is a full
  copy" below.
- **Vim-aware navigation:** press ctrl-h in a shell pane and in a Neovim split
  to confirm the overlay trick still works (anything that changes `mod.open`,
  overlays, or how `keys.json` reaches mods could break it).

## Open

### `space.new` passes `task` as an extra argument
`herdr-app do space.new` with `argv` and `task` appended the task to the argv
(OpenCode then failed with "Unexpected positional argument"), instead of
sending it as the agent's first message. Seen 2026-12-07 with a login-shell
`argv` wrapping `opencode --session …`; possibly only because of the wrapper.
Workaround: start without `task`, wait for idle, then `hc send`. Check whether
it's a Herdr bug before filing.

### Attention dot in the expanded sidebar (workaround in place)
herdr-gpui showed an icon left of a space when an agent in it needed you. The
app shows that only on the collapsed sidebar (a small `●` at the right of the
space's mark, for `blocked` or `done`) and in the Agents panel. So we run
copies of the shipped `main` layout and its sidebar mod:

- `config/herdr-app/layouts/my-main.json`: `main` with every `sheet-side`
  replaced by `my-sheet-side`, and the tab's pane `"veil"` set to `0` (shipped
  `0.15` dims panes other than the selected one).
- `config/herdr-app/mods/my-sheet-side/main.js`: `sheet-side` with its five
  files joined into one (a linked mod's imports can't leave its folder; see
  the Vim item below). Our changes are marked `Personal addition`:
  - worktree rows: one status column in place of the branch icon, drawn like
    the Agents panel: its spinner while `working`, a filled dot in the status
    color for `blocked`/`done`, a hollow dot otherwise (`statusMark`);
  - main rows: a 6 px dot in the left margin for `blocked`/`done`, and the
    Agents panel's spinner in place of the color square, emoji or letter mark
    while `working`, on the rail too;
  - each worktree's GitHub PR (next item).

To redo the copy after an update: `herdr-app do mod.clone
'{"name":"sheet-side","as":"my-sheet-side"}'` and `herdr-app do layout.clone
'{"name":"main","as":"my-main"}'` (both refuse an existing destination, so move
ours aside first), join the files the same way (local imports dropped,
external imports merged, `export` removed except `export default`), reapply the
`Personal addition` blocks, the `my-sheet-side` references and `"veil": 0`, then copy
`main.js`, `mod.json` and `my-main.json` back here.

Ideas: also show a spinner for `working`; tune the dot's position or size.
Proposing it upstream is possible (`defaults/mods/sheet-side/` in
herdrdev/herdr-app), but we decided it's too personal for that.

### Show each worktree's GitHub PR in the sidebar (built 2026-12-07)
Worktree spaces show their PR instead of their branch name, and open it in
one click. Built in `my-sheet-side/main.js` (search `PR_` and `prTick`), as
designed below. Still to try by hand: the right-click menu items (Open PR,
Copy branch, Refresh PRs) and a fresh worktree getting its PR after a push.
Not built: a key for the selected space's PR. The last `gh` failure is
kept in the mod's store under `prs.error`
(`~/.config/herdr-app/data/my-sheet-side/store-*.json`). The first run
renamed every existing worktree space that had a PR.

Design notes:
- **Where:** our `my-sheet-side`. Its `spaces.js` part already runs `git`
  per space (branch, ahead/behind) through the mod API's `exec`, so a PR
  lookup fits next to it.
- **Data:** one GraphQL query per repo (`gh api graphql`, cost 1 point),
  with one `pullRequests(headRefName: <branch>, first: 1)` alias per
  worktree branch: number, title, state, isDraft, url and isInMergeQueue
  (which `gh pr list` can't report). It finds other people's PRs too, so the
  earlier `gh pr list --author @me` plus per-branch `--head` lookups are
  gone (changed 2026-12-07). In the merge queue, `#N` is yellow (`ansi3`)
  and the menu says "in merge queue". Not yet seen on a real queued PR. It
  runs locally even for spaces on another machine (owner/name
  from the repo's `origin` URL). Local git knows nothing about PRs.
  `git ls-remote origin 'refs/pull/*/head'` can map a branch's commit to a
  PR number, but it's still a network call, lists every PR in the repo, and
  has no title, state or draft flag, so we use `gh`.
- **Refresh:**
  - when a worktree's branch or its remote-tracking ref changes. The sidebar
    already watches each repo's refs, and a push updates
    `refs/remotes/origin/<branch>`. Recheck right away and again about a
    minute later, because the PR is usually opened just after the push;
  - when the space is selected;
  - every few minutes, for repos whose worktrees have open or draft PRs, or
    none yet;
  - from a "Refresh PRs" item in the space menu.
  - Rate limits: GitHub's GraphQL API allows 5,000 points per
    hour per user, shared with every other `gh` use (agents included). At
    one call per repo with a few repos, polling every 5 minutes is about
    40 calls an hour. Guards: never query a repo more than once a minute,
    whatever triggers it; stop polling when nothing is pending; back off
    (for example, 30 minutes) after a rate-limit or network error.
    `gh api rate_limit` shows current use.
- **Look (decided):** state only (open, draft, merged; closed too), no
  CI/review marks; agent state stays the attention dot. Rows are one line:
  the space name, then a small dim "tail" on the right (`gitTail()`, today
  branch, `↑ahead`, `↓behind`). Drop the branch and the ahead/behind counts
  everywhere (we rarely share PR branches). The branch goes in the row's
  tooltip and right-click menu ("Copy branch"). A worktree with a PR shows
  only `#6215` tinted by state in the tail. We considered two-line rows;
  with this little left, one line holds everything, so they're dropped
  unless we add more.
- **Name follows the PR:** a space starts with a working title; when its
  PR first appears, rename the space (`space.rename`, truncated by the row
  as usual). If the old name has a `word:` prefix (`migration:`, `flake:`,
  `review:`), keep it: "migration: <PR title>"; otherwise use the PR title.
  Rename only once. Never override a name the person changed by hand after
  that. The mod remembers which spaces it renamed in its store.
- **Open it:** click or Cmd-click on the `#6215` runs `exec("open",
  [url])`. Also add "Open PR" to the space's right-click menu, and maybe a
  key (`ctrl-/ p`) for the selected space's PR.
- **Gotchas:** mods get herdr-core's minimal PATH, so `gh` runs through
  `/bin/sh` with the Nix and Homebrew bin folders added to PATH. Polling is a
  5-second `cx.timer.every` that only acts while the window is visible.
- **Editing linked mods:** `main.js` is a symlink into dotfiles, so editing
  it doesn't always hot-reload. Touch a real file in the mod folder
  (`touch ~/.config/herdr-app/mods/my-sheet-side/jsconfig.json`) to force it.

### Phone access
Ovis (an old-stack plugin, a phone web UI) was dropped in the move. We want a
way to use the new Herdr from a phone. `~/dev/workfiles/nvtunnel` (Caddy with
client-certificate auth on the home network) is kept for that, with no routes
until there's something to serve.

### Vim-aware ctrl-h/j/k/l is a workaround
A `keys.json` binding can't depend on the focused program, so the logic lives
in a mod. The usual way to host a mod (a block in the layout, receiving
`<mod>.<command>`) needs a personal layout. When this was built we weren't
using one, so each key is bound to `mod.open:vimnav-<action>`, which opens a
1×1 frameless overlay on any layout. Now that we run `my-main`, a layout block
is an option too, though it would tie navigation to our copy.
It must be `"kind": "window"` in `mod.json`: the default dialog kind dims the
whole window, which flickers on every keypress.
The mod acts in `init()` and closes itself. Its action comes from the overlay
id (`props().overlay` is `"mod-vimnav-left"`). All five
`mods/vimnav-*/main.js` are symlinks to `mods/vimnav-left/main.js`.
Constraints found along the way (0.1.20):
- `mod.open` takes only a name, so it's one mod folder per action.
- A mod's imports must resolve, after following symlinks, inside its own
  folder ("resolves outside the application directory"), so the folders can't
  share a helper file. Each needs a self-contained `main.js`. Symlinking that
  entry file is fine, because only imports are checked.
- Once an overlay closes, its pending async calls never resume, and pressing
  the key again while it's open closes it (`mod.open` toggles). Navigation is
  therefore synchronous. It uses `panes()[].program.key`, which trails
  starting or quitting Vim by about 0.5 s, instead of `hc get`.
- `pane.go` and `terminal.send_key` only work while the Herdr window is
  frontmost, so scripted tests need it activated first.

Upstream items to check (`gh issue view N -R herdrdev/herdr-app`,
`gh pr view N -R herdrdev/herdr-app`, and the app's release notes in
`~/.config/herdr-app/update-notes-cache.md`). As of 2026-12-04 the maintainer
(ogulcancelik) hadn't commented on any of them, and outside PRs had mostly
stopped being merged after 2026-11-24. His one statement on this topic
([PR #422](https://github.com/herdrdev/herdr-app/pull/422), closing a
built-in Vim-aware navigation PR) was "this should work as a mod with a
keys.json mod section". Look for a maintainer reply first, not just merges.
- [herdr-app#1554](https://github.com/herdrdev/herdr-app/pull/1554) (outside
  PR, unreviewed, merge conflicts): `program:<key>` sections in `keys.json`.
  This would cover local navigation. Remote Neovim without `herdr-app` sets
  an `hc` label `vimnav=<direction>:<timestamp>` only on hitting a split edge,
  and the mounted `vimnav` mod watches for the label change and moves focus. Keep that routing until
  there's a remote handoff. For local-only navigation: delete the `vimnav` mod, bind
  `ctrl-h/j/k/l` → `pane.go:*` in `global`, add `"program:nvim"` and
  `"program:vim"` sections mapping `ctrl-h/j/k/l` → `"terminal"`, and rebind or
  drop `ctrl-/ y` (copy terminal address). Neovim's side
  (`config/nvim/lua/vendor/vim_herdr_navigation.lua`) already calls
  `herdr-app do pane.go` at a split edge.
- [herdr-app#745](https://github.com/herdrdev/herdr-app/issues/745) /
  [#679](https://github.com/herdrdev/herdr-app/issues/679): the same request as
  issues; watch for a different design landing instead of #1554.
- [herdr-app#1111](https://github.com/herdrdev/herdr-app/issues/1111):
  background mods that run without a layout block. This would let one
  `vimnav` mod take `vimnav.<command>` keys on any layout, replacing the
  overlay trick.

### Resize flicker fix
A fix is pushed to our fork (`~/dev/herdr-app`, branch
`fix/resize-padding-flicker`). An upstream issue was drafted but not filed;
review both, then file the issue and/or open a PR.

### keys.json is a full copy, not overrides (upstream)
Herdr has no defaults layer under `keys.json`. If the file is missing, Herdr
writes the defaults; if it's byte-for-byte an old shipped copy, Herdr updates
it; otherwise it's used as is (`src/keys.rs`). So our file repeats every
default to add 11 bindings. Against shipped 0.1.20 ours adds: `ctrl-h/j/k/l`
(vimnav), `ctrl-/ y`, `ctrl-/ f`, `ctrl-;` (`pane.zoom`), `cmd-j`/`cmd-k`
(space next/prev), and `cmd-{`/`cmd-}` (tab prev/next). The last pair is
redundant: the docs say `cmd-shift-[`, a default, matches the same keypress.
Upstream: [herdr-app#651](https://github.com/herdrdev/herdr-app/issues/651)
asks for overrides on top of the defaults (`null` unbinds), or a command
listing missing defaults. Open since 2026-11-06 with no reply. Once it
lands, cut `keys.json` down to our bindings.
Until then, an option: keep only our bindings in dotfiles and generate
`keys.json` from the installed version's shipped defaults plus them, with a
script run after updates or from `renix`.

### Splits don't get the login shell's environment
`pane.split` with `argv` runs the program directly, unlike `tab.new` and
`space.new`, so OpenCode exits with a server error. Spork's split
(`plugins/opencode/spork/herdr-app.ts`) wraps argv in `zsh -lic` to work around
it. Worth reporting upstream; drop the wrapper once fixed.

### Background programs get a minimal PATH
herdr-core runs with `/usr/bin:/bin:/usr/sbin:/sbin`, so ssh `ProxyCommand`s
for machines must use absolute paths (mg-sandbox uses
`/opt/homebrew/bin/gcloud` in `~/.ssh/config`).

### terminal-browser doesn't render well in Herdr (upstream bugs; parked)
We wanted a browser tab inside Herdr (the app has no web view; mods can't
use one). `terminal-browser` (v0.16.7) runs in a Herdr terminal, but it's
not usable yet. It draws pages as Kitty images, and Herdr 0.1.20 mishandles
them:
- **Flicker:** Herdr deletes the old image and paints the pane before the new
  one arrives, ignoring the synchronized-update block (`?2026`).
- **Slow:** Herdr refuses file and shared-memory images, so every frame goes
  inline as base64.
- **Holes:** patches land a few pixels off (#1201), and large updates sent
  close together are rejected and the image dropped (#1830).

terminal-browser treats the new app as Ghostty. Its Herdr support is for the
old stack only (`HERDR_PANE_ID`).

What we tried (December 2026), all reverted to defaults since
(`~/.config/terminal-browser/settings.json` is `{}`):
- `render.presenter patched` (send only changed regions): much less flicker,
  but large black blocks where parts of a GitHub diff should be.
- Adding `render.tiles on` (non-overlapping tiles instead of patches over a
  base image) and `render.imageRate 2` (2 MB/s cap, aimed at #1830): the
  blocks stayed. The tiles setting may not have applied, since terminal-browser's
  background daemon was never restarted (`terminal-browser shutdown`).
- `debug.logFile on` writes `~/.local/state/terminal-browser/logs/engine.jsonl`,
  but only after a daemon restart. We never got a log.

To pick this up again:
- Restart the daemon after changing settings.
- Use the log to tell misplaced patches from rejected images.
- An agent can open a test split beside its own pane
  (`herdr-app do pane.split`, then `pane.focus` back). `screencapture` failed
  without Screen Recording permission, but `herdr-app shot [file.png]` saves
  the Herdr window's current frame and should work instead (not yet tried).

Upstream: [#1844](https://github.com/herdrdev/herdr-app/issues/1844) (this
exact case, with `presenter patched` as the workaround),
[#1218](https://github.com/herdrdev/herdr-app/issues/1218),
[#1201](https://github.com/herdrdev/herdr-app/issues/1201) (fix branches
offered), [#498](https://github.com/herdrdev/herdr-app/issues/498),
[#1830](https://github.com/herdrdev/herdr-app/issues/1830). Recheck these after
Herdr updates.

Once it works, ideas:
- A key binding that opens a browser tab.
- A `link_handlers` mod in `my-main` that opens Cmd-clicked URLs in it.

### Comment on highlighted text (built 2026-12-31)
Our `quote-comment` mod (cmd-e) quotes the highlighted text with a comment
into the prompt, unsent. It reads the clipboard (copy on select) and pastes
through it, because Herdr has no command to paste given text into a terminal.
OpenCode's `prompt.paste: full` keeps the quote visible. Marks beside commented
rows need herdr-app#1997.

### Not yet tested since the move
- pane-picker (ctrl-/ f): ctrl+y (copy) and ctrl+t (agents/all toggle). Enter
  works.
- `herdr-title`: a new OpenCode should be titled `project:main:<tab>`.
- Spork: `/spork tab`, `/spork right`, `/spork worktree` (failures log to
  `~/.local/state/spork/failures.jsonl`).

### Dropped in the move, to rebuild some day
`auto-alias`, and the `herdr-orca` agent (the app's helper agents and
`hc wait --children` overlap with it).
