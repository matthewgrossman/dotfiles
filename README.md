# New machine

Install Git first (`sudo apt-get install -y git` on Debian; on macOS sign in
to Apple ID, start updates and let `git` install the Command Line Tools).

```sh
git clone https://github.com/matthewgrossman/dotfiles.git ~/dotfiles
```

Choose **one** machine. `setup.sh` installs Determinate Nix if missing,
activates the named configuration and sets up the shell. On systemd Linux it
also enables user lingering so services start at boot and survive logout.

| Machine | First activation |
|---|---|
| Personal Mac (Apple Silicon) | `~/dotfiles/setup.sh ~/dotfiles#macbook` |
| eq14 (Debian) | `~/dotfiles/setup.sh ~/homelab#eq14` |
| rpi4agoura (64-bit Ubuntu) | `~/dotfiles/setup.sh ~/homelab#rpi4agoura` |

For either homelab node, first follow the [homelab setup instructions](https://github.com/matthewgrossman/homelab#first-setup)
for the host prerequisites and Git access. For work machines,
use the target listed in `~/dev/workfiles/README.md`.

See [nix.md](nix.md) for ownership, adding hosts and maintaining them.

## Existing machines

On a work machine updating to the shared builders, read the
[one-time migration guide](nix-migration.md) **before `renix`**, even if the
machine already has a named target.

Rebuild with `renix`. It reads the flake to use from
`~/.config/dotfiles/flake`, which each setup writes. On its own, `renix`
applies only the Home Manager part (config files, CLI packages) in a few
seconds, without sudo. On a Mac, `renix --system` runs the full
`darwin-rebuild`, which is needed for casks, macOS defaults and other system
settings.

`renix eq14` or `renix mg@rpi4agoura` uses SSH to update and rebuild an
already bootstrapped host. Push first: it fast-forwards the host's own Git
checkouts, not files from your laptop. See [remote rebuilds](nix.md#remote-rebuilds).

`nix/modules/links.nix` links tracked configuration from `config/`.
Edits to existing linked files under `config/` apply immediately, since Home Manager
links those files straight to this checkout. Adding or removing files there,
and changes under `nix/` or to `flake.nix`, apply on the next `renix` (other
machines `git pull` first). Homelab and workfiles pin dotfiles in their own lock
file, but `renix` builds them against `~/dotfiles` as it is, uncommitted
changes included; `renix --pinned` uses the locked commit.

## macOS
Setup installs Homebrew before activating nix-darwin. If nix-darwin refuses
to replace an existing `/etc/zshrc` or `/etc/bashrc`, rename the conflicting
file to `*.before-nix-darwin` and rerun the same command. Personal casks live
in `nix/hosts/macbook.nix`.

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

`nix/modules/darwin.nix` handles most macOS defaults, but AFAIK these still require manual clicking:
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
`config/herdr-app/` holds the Herdr desktop app's keys, settings, and our mods:
`vimnav-*` (Vim-aware ctrl-h/j/k/l, ctrl-/ y copies the terminal's address)
and `pane-picker` (ctrl-/ f: pick a terminal and type `hc <address>`, or ctrl+y
to copy it). We use `my-main`, a copy of the shipped `main` layout whose
sidebar is our copy of `sheet-side` (`mods/my-sheet-side`), for an attention
dot on each space; see `herdr_todo.md`. Home Manager
(`nix/modules/links.nix`) links these files individually, because the app writes
generated files next to them. The app is the `herdr-app` Homebrew cask
(`nix/modules/darwin.nix`); it updates itself, and `hc` along with it.

OpenCode plugins for it live in `plugins/opencode/`: `herdr-title` names
sessions `project:worktree:tab`, and `spork` forks a conversation into a new
tab, split or worktree space. OpenCode's working/idle status reaches the app
natively, with no plugin.

### Herdr todo
`herdr_todo.md` tracks changes we want, workarounds to revisit, upstream items
to watch, and what to check after each Herdr update. When asked to "check on
Herdr", go through it.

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
Home Manager (`nix/modules/skills.nix`) links each skill into `~/.agents/skills`
(OpenCode, Codex, Pi) and `~/.claude/skills` (Claude Code):

- Local skills live in `skills/<name>/SKILL.md` and link to this checkout, so
  edits apply immediately. A new skill needs `git add`, then `renix`.
- Third-party skills are listed in `nix/modules/skills.nix`, from repos
  added as flake inputs in `flake.nix`. Update them with
  `nix flake update <input>`, then `renix`.

Removing a skill from either place and running `renix` removes its links.
Skills other tools install into those folders are left alone; `ls -l` on
either folder shows everything installed.

## Pi
Pi's global configuration is tracked in `config/pi/`. `PI_CODING_AGENT_DIR` is
set to `$XDG_CONFIG_HOME/pi`, so Home Manager (`nix/modules/links.nix`)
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
Linux hosts use standalone Home Manager. Setup backs up conflicting files
with a `.before-home-manager` suffix and makes Home Manager's zsh the login shell.

## wsl2 / ubuntu (older apt-based setup)
1. Ensure you have github-allowlisted ssh keys
1. Run the following:
```bash
$> git clone git@github.com:matthewgrossman/dotfiles.git
$> cd dotfiles
$> sh windows/setup_wsl.sh
```
