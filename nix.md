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

## Adding a host

Add `nix/hosts/<name>.nix` in the owning checkout. Register its name once as
a key in `flake.nix`. For example, in a downstream flake:

```nix
homeConfigurations = dotfiles.lib.mkLinuxHosts {
  repo = "homelab"; # relative to the managed user's home
  modules = [ sops-nix.homeManagerModules.sops ]; # optional, all Linux hosts here
  hosts.eq14 = {
    system = "x86_64-linux";
    module = ./nix/hosts/eq14.nix;
  };
};
```

For workfiles use `repo = "dev/workfiles"`. For Macs use `darwinConfigurations`
and `mkDarwinHosts` with the same arguments. Set `home.username` on Linux;
on macOS set `system.primaryUser`, that user's home and `system.stateVersion`.
The builders import the platform base and derive `~/.config/dotfiles/flake`
from the managed home, checkout and host key. Never hand-edit this file.

Name the downstream input `dotfiles` and make its `nixpkgs` and `home-manager`
inputs follow the owner's versions. The builders use those inputs. Track new
files with `git add`, document the bootstrap command and prerequisites, then
check the generated target before activating. For example:

```sh
nix eval --raw ~/homelab#'homeConfigurations.eq14.config.xdg.configFile."dotfiles/flake".text'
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
