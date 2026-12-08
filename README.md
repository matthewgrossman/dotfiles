## macos
### Bootstrapping a new Mac
1. Sign in to Apple ID and start any macOS updates.
1. Clone this repo (`git` prompts to install the Command Line Tools) and run
   the setup script. It installs Homebrew and Determinate Nix if missing, then
   activates nix-darwin. The personal Mac is the default; another Mac passes
   its own flake, e.g. the work Mac's `~/dev/workfiles#darwin`:
   ```sh
   git clone https://github.com/matthewgrossman/dotfiles.git ~/dotfiles
   ~/dotfiles/setup.sh
   ```
   `setup.sh` runs `darwin/setup.sh` or `linux/setup.sh` depending on the OS.
   *(If nix-darwin refuses to replace an existing `/etc/zshrc` or `/etc/bashrc`, rename them to `*.before-nix-darwin` and re-run.)*

After that, rebuild with `renix`. It reads the flake to use from
`~/.config/dotfiles/flake`, which each setup writes. On its own, `renix`
applies only the Home Manager part (config files, CLI packages) in a few
seconds, without sudo. On a Mac, `renix --system` runs the full
`darwin-rebuild`, which is needed for casks, macOS defaults and other system
settings.

Edits to existing files under `config/` apply immediately, since Home Manager
links those files straight to this checkout. Adding or removing files there,
and changes under `nix/` or to `flake.nix`, apply on the next `renix` (other
machines `git pull` first). The work profiles pin dotfiles in their own lock
file, but `renix` builds them against `~/dotfiles` as it is, uncommitted
changes included; `renix --pinned` uses the locked commit. See the workfiles
README.

For another Mac, import this flake's `darwinModules.default` from a separate
profile and set `system.primaryUser`, that user's `users.users.<name>.home`,
`system.stateVersion`, and its flake in
`home-manager.users.<name>.xdg.configFile."dotfiles/flake".text`. Casks only
the personal Mac needs live in `nix/personal/darwin.nix`.

The first casks installed are `google-drive` and `keepassxc` to unblock logins:
1. Sign into Google Drive
1. Open KeePassXC with `gdrive://sync/pwdb.kdbx`

#### KeePassXC
1. Enable browser integration in Settings > Browser Integration
1. Disable "Lock databases when the session is locked or the lid is closed"
1. Prevent KeePassXC from replacing the database file so KeePassium does not lose its file reference:
   - Go to Settings > General > Basic Settings > File Management
   - Enable "Use alternative saving method" and select "Directly write to database file (dangerous)"
   - Enable "Backup database file before saving"
   - If KeePassium already lost the file reference, open the existing database again from KeePassium's Databases screen
   - See the [KeePassium troubleshooting guide](https://support.keepassium.com/kb/database-does-not-exist/) for details

#### SOPS age key
The `homelab` repository uses [SOPS](https://github.com/getsops/sops) with
[age](https://github.com/FiloSottile/age) to keep secrets encrypted in Git. To
edit or decrypt those secrets on a new computer, retrieve the SOPS age private
key from the password manager and install it at SOPS's default key location:

```sh
mkdir -p ~/.config/sops/age
# use keepassxc to download keys.txt to `~/.config/sops/age/keys.txt`
```

Never commit or otherwise copy this private key into either repository.

#### Homelab CA
My self-hosted services use HTTPS certificates from my own CA, and accept only
my devices (mTLS). Each device trusts the CA once; after that, a new server
just needs a certificate from it, and nothing changes on the devices.
[mkcert](https://github.com/FiloSottile/mkcert) issues the certificates;
`.zshrc` points it at the CA with `CAROOT=~/dev/certs`. Never run
`mkcert -install`: it would make this Mac trust the CA.

`~/dev/certs` is never committed, and is backed up as one attachment on the
"Homelab CA" entry in KeePassXC:

| File | What | Who gets a copy |
|---|---|---|
| `rootCA.pem` | The CA's certificate, "homelab CA" (10 years, until Oct 2036) | Devices, to trust servers; servers, to check devices |
| `rootCA-key.pem` | The CA's private key | Nobody |
| `clients.pem` | Every allowed device's certificate | Servers, which accept only these |

Issuing any certificate needs both `rootCA.pem` and `rootCA-key.pem`.
`clients.pem` is my list; each server has its own copy, so any change to it
means updating every server.

Back up after every change, and restore on a new computer:

```sh
tar -czf certs.tgz -C ~/dev certs       # attach to the "Homelab CA" entry, then delete
mkdir -p ~/dev && tar -xzf certs.tgz -C ~/dev
```

##### Creating the CA (once)
mkcert would name its own CA after this Mac and user, so it's made with openssl:

```sh
mkdir -p ~/dev/certs && cd ~/dev/certs
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:P-256 -nodes -days 3650 \
  -keyout rootCA-key.pem -out rootCA.pem -subj "/CN=homelab CA" \
  -addext "basicConstraints=critical,CA:TRUE,pathlen:1" \
  -addext "keyUsage=critical,keyCertSign,cRLSign"
```

`pathlen:1` lets it sign intermediate CAs, but not intermediates of those.

##### Adding an intermediate CA
For a machine that should issue its own certificates without the root key.
It's limited to one domain, so its key can't be used to impersonate other
sites to my devices. Devices need nothing new.

```sh
cd ~/dev/certs && d=lab.mrg.lol && t=$(mktemp -d)
openssl genpkey -algorithm EC -pkeyopt ec_paramgen_curve:P-256 -out $t/key.pem
openssl req -new -key $t/key.pem -subj "/CN=homelab $d CA" |
  openssl x509 -req -CA rootCA.pem -CAkey rootCA-key.pem -days 1826 -out $t/cert.pem \
    -extfile <(printf '%s\n' "basicConstraints=critical,CA:TRUE,pathlen:0" \
      "keyUsage=critical,keyCertSign,cRLSign" "nameConstraints=critical,permitted;DNS:$d" \
      "subjectKeyIdentifier=hash" "authorityKeyIdentifier=keyid")
```

Give the machine `$t/cert.pem` and `$t/key.pem` (then `rm -rf $t`). There,
mkcert issues from it with `CAROOT` pointing at a folder holding them as
`rootCA.pem` and `rootCA-key.pem`. Servers must send their certificate
followed by the intermediate's, and every host name must be under the domain.
Name devices like email addresses (`mkcert -client ... iphone@homelab`), which
the limit doesn't cover. Intermediates last 5 years; renew the same way.

##### Adding a server, or renewing its certificate
Server certificates last 825 days (iOS's limit). Use a name that resolves to
the server, e.g. a wildcard under `mrg.lol`:

```sh
mkcert '*.home.mrg.lol'   # writes ./_wildcard.home.mrg.lol.pem and -key.pem
```

Give the server those two files, plus `rootCA.pem` and `clients.pem` if it
should require my devices, then delete the local copies. Server certificates
aren't backed up; issue a new one when needed.

##### Adding a device
E.g. an iPhone:

```sh
cd ~/Downloads
mkcert -client -pkcs12 -p12-file iphone.p12 iphone     # password: changeit
openssl pkcs12 -legacy -in iphone.p12 -passin pass:changeit -nokeys -clcerts |
  openssl x509 >>~/dev/certs/clients.pem
```

1. AirDrop `~/dev/certs/rootCA.pem` and `iphone.p12` to the phone (if iOS
   doesn't recognize the `.pem`, copy it to a `.crt` name first).
2. Settings → General → VPN & Device Management: install both (the `.p12`
   password is `changeit`).
3. Settings → General → About → Certificate Trust Settings: turn on full trust
   for "homelab CA". iOS doesn't do this on its own, and without it the phone
   silently drops connections.
4. Delete `iphone.p12` from the Mac.
5. Back up `~/dev/certs`, and update `clients.pem` on every server. Until then
   they reject the new device.

A device certificate can also come from an intermediate CA. It's still one
identity for every server, but servers should trust that intermediate's
certificate alongside `rootCA.pem`, rather than rely on the device to send it.

##### Revoking a device
Delete its block from `clients.pem` (list them with
`openssl crl2pkcs7 -nocrl -certfile ~/dev/certs/clients.pem | openssl pkcs7 -print_certs -noout`),
then back up and update every server, as when adding one. Caddy refuses to
start with an empty `clients.pem`, so to revoke the last device, stop the
servers instead.

`nix/darwin.nix` handles most macOS defaults, but AFAIK these still require manual clicking:
1. Disable cmd-space for spotlight in keyboard settings (and modify alfred to use this instead)
1. Map Caps Lock to Control in System Settings > Keyboard > Keyboard Shortcuts > Modifier Keys
1. Select the denser scaled resolution in System Settings > Displays
1. Set up the display arrangement for the desk in System Settings > Displays > Arrange
1. Turn off auto-brightness in Displays
1. Enable bluetooth in the top bar

#### Alfred
1. Enter the powerpack info, search gdrive for "alfred"
1. Point the settings at `gdrive://sync/alfred.kdbx`
1. Change the theme
1. Enable clipboard history

#### Steermouse
1. Search email for "steermouse" to get the registration info.
1. If you haven't in awhile, export the profile from the old machine into `gdrive://sync/`
1. Import settings of `gdrive://sync/Default.smsetting_app`
1. The most recent time I did this, I had issues that simply restarting resolved. I also had to unplug my dock, which was wild.


## Herdr
`config/herdr/config.toml` holds shared daemon/TUI settings;
`config/herdr/config-gpui.local.toml` holds GUI overrides and reloads automatically.
Home Manager (`nix/links.nix`) links tracked files into `~/.config/herdr/` individually, leaving
generated defaults (`config-gpui.toml`), runtime data, and credentials outside Git.

`config/herdr-app/` holds the Herdr desktop app's keys, settings, and the
`vimnav-*` mods. We use the shipped `main` layout as-is. Home Manager
(`nix/links.nix`) links these files individually, because the app writes
generated files next to them.

### Herdr migration status (check this periodically)
We're moving from the old stack (`herdr` TUI + herdr-gpui, `config/herdr/`) to
the new Herdr app (`dev.herdr.app` + `hc`/herdr-core, `config/herdr-app/`).
When asked to "check on Herdr", an agent should go through this list: look at
the upstream items, report what changed, and propose the follow-ups below.
The new app's own docs are `~/.config/herdr-app/AGENTS.md` (rewritten every
release) and `hc --skill`. The `herdr*` agent skills describe the *old* stack.

**1. Vim-aware ctrl-h/j/k/l is a workaround.** A `keys.json` binding can't
depend on the focused program, so the logic lives in a mod. The usual way to
host a mod (a block in the layout, receiving `<mod>.<command>`) needs a
personal clone of `main`, which then never gets upstream layout updates. We
did that before and don't want it. Instead each key is bound to
`mod.open:vimnav-<action>`, which opens a 1×1 frameless overlay on any layout.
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
  This is the fix we want. Once released: delete the `vimnav-*` mods, bind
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
  `vimnav` mod take `vimnav.<command>` keys on the shipped `main`, replacing
  the overlay trick.
- Anything that changes `mod.open`, overlays, or how `keys.json` reaches
  mods could break the overlay trick: after updates, press ctrl-h in a shell
  pane and in a Neovim split to confirm it still works.

**2. `keys.json` doesn't pick up new default shortcuts**, because we've edited
it. After updates, diff it against the shipped
`defaults/keys.macos.json` for the installed tag in herdrdev/herdr-app and add
anything new.

**3. Not migrated yet (deferred on purpose):**
- OpenCode integrations still on the old `herdr` CLI / `HERDR_*` env vars:
  `~/.config/opencode/herdr-opencode`, `plugins/opencode/herdr-title`,
  `plugins/opencode/spork/herdr-tui.ts` (needs an `hc` placement), and the
  `config/opencode/skills/herdr-orca` skill (`HERDR_WORKSPACE_ID`).
- TUI plugins in `plugins/herdr/`: `pane-picker` (inserts `herdr <pane-id>`;
  the app's equivalent would be `hc` addresses like `t7`) and `auto-alias`
  (`hc run --name` probably covers it). `~/dev/herdr-openshell` needs porting
  or dropping.
- Cleanup once the old stack is retired: the `penso/tap/herdr-gpui` cask in
  `nix/darwin.nix`, `config/herdr/`, its `nix/links.nix` entries, the stale
  `~/.config/herdr/plugins/config/*` folders, and the old-stack text at the
  top of this section. The new app and `hc` are installed by their own
  installers and update themselves; nothing in Nix manages them.

## Rex
`config/rex/init.lua` carries over the Herdr keybindings that differ from Rex's
defaults. This includes `cmd+j`/`cmd+k` and `ctrl+1..9` for sessions, `ctrl+;`
for zoom, the `ctrl+/` prefix, and Vim-aware `ctrl+h/j/k/l`. Rex doesn't watch
the file, so run `rex config reload` after editing it.

The **New Worktree** action (`rex do new_worktree name=BRANCH`, or the command
palette) creates a session named `PROJECT/BRANCH` whose first tab runs `wt
switch --create BRANCH` in the focused pane's repository. `PROJECT` is the
current session's label up to its first `/`, and the new session is placed after
the project's other sessions. Without a name it picks one such as
`amber-summit-8341`.

Neovim's half of the Vim-aware navigation is `config/nvim/lua/vim_rex_navigation.lua`.
`init.lua` loads it only inside Rex (when `REX_SESSION` is set), the same way it
loads the Herdr version inside Herdr.

The theme, font size, appearance, and sounds are Rex app settings, not config.
Set them in Rex's Settings window.

## Agent skills
Home Manager (`nix/skills.nix`) links each skill into `~/.agents/skills`
(OpenCode, Codex, Pi) and `~/.claude/skills` (Claude Code):

- Local skills live in `skills/<name>/SKILL.md` and link to this checkout, so
  edits apply immediately. A new skill needs `git add`, then `renix`.
- Third-party skills are listed in `nix/third-party-skills.nix`, from repos
  added as flake inputs in `flake.nix`. Update them with
  `nix flake update <input>`, then `renix`.

Removing a skill from either place and running `renix` removes its links.
Skills other tools install into those folders are left alone. `skills` lists
everything installed, with where each skill comes from.

## Pi
Pi's global configuration is tracked in `config/pi/`. `PI_CODING_AGENT_DIR` is
set to `$XDG_CONFIG_HOME/pi`, so Home Manager (`nix/links.nix`)
symlinks tracked Pi files into `~/.config/pi/`. That destination remains a real
directory because Pi also stores credentials, sessions, trust decisions,
downloaded model metadata, and installed package data alongside its config.
Only the explicitly tracked files are symlinked into the repository. Pi may
update runtime metadata in the tracked `settings.json` file.

After bootstrapping, authenticate Pi separately with `/login`; credentials are
not stored in this repository. Packages listed in the tracked settings are
installed by Pi when needed.

Work-specific Pi config lives in the `~/dev/workfiles/pi` package, listed in
the tracked settings. Pi skips local packages that don't exist.

## Useful tools
A persistent bookmark list of handy web tools.

- [gif.statico.io](https://gif.statico.io/) — GIF tool

## windows
1. Open `Powershell` **as administrator** and run the following:
    ```powershell
    winget install -e Git.Git
    cd $HOME
    git clone https://github.com/matthewgrossman/dotfiles
    powershell -ExecutionPolicy Bypass -File .\dotfiles\windows\setup.ps1
    ```

There are some apps that can't be installed via that script:
- The NVIDIA app
- AMD Chipset Driver ("Adrenalin")

## linux (Home Manager)
Linux hosts use standalone Home Manager, split like the Macs: the shared
`homeManagerModules.linux` (`nix/linux.nix`), plus `nix/personal/linux.nix`
for the personal x86_64 machine (`#linux`, user `mg`):

```sh
sudo apt-get install -y git   # if missing
git clone https://github.com/matthewgrossman/dotfiles.git ~/dotfiles
~/dotfiles/setup.sh
```

It installs Determinate Nix if missing, activates Home Manager (renaming files
in the way with a `.before-home-manager` suffix), and makes Home Manager's zsh
the login shell. After that, rebuild with `renix`.

Another Linux profile imports `homeManagerModules.linux` from a separate flake
and sets `home.username` and its own flake in
`xdg.configFile."dotfiles/flake".text`, then runs
`~/dotfiles/setup.sh <flake>#<name>`, e.g. the work hosts'
`~/dev/workfiles#linux`.

## wsl2 / ubuntu (older apt-based setup)
1. Ensure you have github-allowlisted ssh keys
1. Run the following:
```bash
$> git clone git@github.com:matthewgrossman/dotfiles.git
$> cd dotfiles
$> sh windows/setup_wsl.sh
```
