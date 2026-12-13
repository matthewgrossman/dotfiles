# Nix: one machine, one target

`setup.sh` establishes the machine once. `renix` maintains it. A new machine
chooses a named target explicitly, never a platform or an inferred hostname.
The target is a stable label, independent of the username and OS hostname.
For example, eq14 can move from Debian to NixOS and keep `homelab#eq14`.

## Where changes belong

- **dotfiles** provides shared preferences, platform modules, the host builders,
  bootstrap and rebuild commands. It also owns personal hosts in `nix/hosts/`.
- **workfiles** and **homelab** are siblings. Each consumes the shared base,
  owns its lock file and adds its own machines, policies or services. Neither
  imports a personal machine or the other sibling. Avoid host checks in the base.
- Put a setting in the narrowest module that needs it. Share it within an
  owning repo when multiple hosts need it. Promote it to dotfiles only when
  it belongs on personal machines too. Linux and Darwin are reusable modules,
  not deployment targets.

## Reading a configuration

Start at `nix/hosts/<name>.nix` to answer “what does this machine use?”
Follow an import to find out how that choice works.

| Location | Responsibility |
|---|---|
| `flake.nix` | List dependencies, export modules and register named machines. |
| `dotfiles/nix/lib/` | Construct configurations, pass module arguments, integrate Home Manager and record the `renix` target. |
| `nix/hosts/` | Choose the shared environment, platform and workloads explicitly, plus machine-specific settings. |
| `nix/modules/` | Implement each choice. Keep supporting details together, e.g. the Drive mount with KeePass backup. |

Use ordinary Nix `imports` for independent choices. A module may import its
implementation details (agents includes installers and skills), but a platform
must not silently select common, and a builder must not select workloads.
Introduce options when callers need different settings, not just to switch
an imported module on. Keep `inputs` (the owner's flake inputs) distinct from
`dotfiles` (the shared flake). Builders supply both to host modules.

## Composing features

The same layout works in all three repositories. Keep the files for a feature
together, including its packages, config links, services and any platform-specific
implementations. A single file is enough until it needs a directory. For example,
`terminals/` shares config between a Linux user module and a Darwin system module.
Hosts select features; there is no automatic discovery or host registry elsewhere.

| Import from `dotfiles.homeManagerModules` | Provides |
|---|---|
| `common` | Home Manager defaults and user service restart policy |
| `linux` | Standalone Linux integration and login Zsh |
| `shell` | Zsh config including `renix`, navigation, Git and Neovim |
| `development` | Toolchains and developer tools, Zed and worktrunk config |
| `operations` | System, network and data tools, SOPS, Ansible and rclone |
| `agents` | OpenCode, Codex, Pi, instructions and skills |
| `linuxTerminals` | Terminal configs, Herdr CLI and Rex user service |

Start a small standalone Linux node with `common`, `linux` and `shell`.
On macOS use `dotfiles.darwinModules.default` for the system and `common`
and `shell` for the user. Select `darwinModules.apps`, `preferences` and
`terminals` independently. See the [desktop](nix/hosts/desktop.nix) and
[MacBook](nix/hosts/macbook.nix) for fully equipped examples.

For a new top-level `config/` directory, declare its owner. Use `nix/lib/links.nix`
like [shell.nix](nix/modules/shell.nix): `directories` links whole directories;
`files` links tracked files individually where applications write state. A feature
that isn't imported shouldn't install its tools or link its files.

## Adding a host

Add `nix/hosts/<name>.nix` in the owning checkout. Register its name once as
a key in `flake.nix`. For example, in a downstream flake:

```nix
homeConfigurations = dotfiles.lib.mkLinuxHosts {
  inherit inputs; # bind with outputs = inputs@{ dotfiles, ... }: ...
  repo = "homelab"; # relative to the managed user's home
  hosts.eq14 = {
    system = "x86_64-linux";
    module = ./nix/hosts/eq14.nix;
  };
};
```

For workfiles use `repo = "dev/workfiles"`. In the Linux host file:

```nix
{ dotfiles, inputs, ... }:
{
  imports = [
    dotfiles.homeManagerModules.linux
    dotfiles.homeManagerModules.common
    dotfiles.homeManagerModules.shell
    dotfiles.homeManagerModules.operations
    inputs.sops-nix.homeManagerModules.sops
    ../modules/secrets.nix
    # ...other workloads selected by this host
  ];
  home.username = "mg";
}
```

For Macs use `darwinConfigurations` and `mkDarwinHosts` with the same
arguments. See [macbook.nix](nix/hosts/macbook.nix): import
`dotfiles.darwinModules.default` at the system level and put
the shared user modules in `home-manager.users.<user>.imports`.
Set `system.primaryUser`, that user's home and `system.stateVersion`.
The builders derive `~/.config/dotfiles/flake`
from the managed home, checkout and host key. Never hand-edit this file.

Name the downstream input `dotfiles` and make its `nixpkgs` and `home-manager`
inputs follow the owner's versions. Darwin owners also provide `nix-darwin`
following their `nixpkgs`. Track new
files with `git add`, document the bootstrap command and prerequisites, then
check the generated target before activating. For example:

```sh
nix eval --raw ~/homelab#'homeConfigurations.eq14.config.xdg.configFile."dotfiles/flake".text'
```

## Lightweight check

After Nix edits, run this from each affected checkout. It evaluates the named
configurations without building or activating them. No CI or extra tools required.

```sh
nix flake check --no-build --all-systems --no-write-lock-file
```

For shared changes, also run it in each available downstream checkout with
the same local input that `renix` uses:

```sh
nix flake check --no-build --all-systems --no-write-lock-file \
  --override-input dotfiles "git+file://$HOME/dotfiles"
```

## Activation and updates

Bootstrap uses the owning lock file. Day to day, `renix` reads the recorded
target and builds downstream flakes against local `~/dotfiles`, including
uncommitted edits to tracked files. `renix --pinned` uses the locked input.
Use `renix --system` for system-level Mac changes. To adopt a shared change
in a downstream lock, publish dotfiles first, then run `nix flake update dotfiles`
in the owning repo, verify with `renix --pinned` and commit the lock file.

When renaming a target, switch explicitly once on each affected machine.
The old generation still points to the old name until activation succeeds.
