# Nix: one machine, one target

`setup.sh` installs Nix and activates an explicit `checkout#machine` once.
`renix` maintains that machine. The target is independent of the username and
platform. See the [README](README.md) for bootstrap commands.

## Ownership

| Repository | Machines |
|---|---|
| `~/dotfiles` | Personal MacBook (`#macbook`) |
| `~/homelab` | eq14, rpi4agoura and other homelab nodes |
| `~/dev/workfiles` | Work VPS and work MacBook |

Ownership says where to put configuration, not what a machine inherits.
Each repo has its own flake, lock, `nix/hosts/` and `nix/modules/`. Dotfiles
also exports reusable modules and the builders in `nix/lib.nix`. Workfiles
and homelab are siblings; neither imports another machine's configuration.
Only register actual machines when they are managed by Nix.

## Composition

Start with the host file. It selects shared modules and local additions.
Keep related settings together. Extract a module for an independent responsibility,
actual reuse, or when a file gets hard to navigate. Avoid speculative profiles,
per-package-category files and host checks inside shared modules.

- `homeManagerModules.common` provides the SSH essentials (Zsh config, `renix`,
  Git, Neovim, tmux and diagnostics).
- `homeManagerModules.linux` adds standalone Linux integration and Zsh.
  These two imports are enough for `rpi4agoura`.
- `homeManagerModules.development` adds workstation tools, coding agents,
  skills, extra config links and Linux terminal tools. Import it on development
  hosts such as eq14 and the MacBook. Omit it elsewhere. Use imports for
  composition, not custom enable flags. External installers don't uninstall
  existing binaries when you remove the import.
- `darwinModules.default` provides macOS settings, apps and CLI additions.
  Select user modules under `home-manager.users.<user>.imports` as in
  [macbook.nix](nix/hosts/macbook.nix). Personal casks belong in the host.

## Adding a machine

Register the name once in the owning flake. For example, in homelab:

```nix
outputs = inputs@{ dotfiles, ... }: {
  homeConfigurations = dotfiles.lib.mkLinuxHosts {
    inherit inputs;
    repo = "homelab";
    hosts.eq14 = {
      system = "x86_64-linux";
      module = ./nix/hosts/eq14.nix;
    };
  };
};
```

Use `darwinConfigurations` and `mkDarwinHosts` for macOS. `repo` is relative
to the user's home (`dev/workfiles` for work). Builders provide `dotfiles` and
the owner's `inputs` to modules and derive `~/.config/dotfiles/flake` from
the managed home, repo and host key. Never edit that generated file by hand.

Name the shared input `dotfiles`; make its `nixpkgs` and `home-manager` inputs
follow the owner's versions. Darwin owners also provide `nix-darwin` following
their `nixpkgs`. Track new files with Git and document the bootstrap command.

## Check and apply

Run `nix flake check --no-build --all-systems --no-write-lock-file` in each
affected checkout. For shared changes, also check available downstream repos
with local dotfiles, especially homelab for Linux coverage:

```sh
nix flake check --no-build --all-systems --no-write-lock-file \
  --override-input dotfiles "git+file://$HOME/dotfiles"
```

Bootstrap uses the owning lock. `renix` uses local dotfiles, including tracked
edits. Use `renix --system` for system-level Mac changes. To update a downstream
pin, publish dotfiles first, run `nix flake update dotfiles` in the owner,
verify with `renix --pinned` and commit the lock. A renamed target needs one
explicit switch before `renix` can read its new name.

## Remote rebuilds

`renix <ssh-target>` uses normal SSH aliases, without agent forwarding. The
target's recorded flake selects its checkout and machine. Its own Git access
must work noninteractively. Use `setup.sh` on the host once before remote use.

Push the changes you want deployed. The remote checks `~/dotfiles` and the
owning checkout (once if identical), fetches their same-named branches on
`origin`, then fast-forwards both and runs the updated local `renix` there.
Dirty trees, untracked files, detached branches and local-only commits block
the update. No automatic stashes or resets. If activation fails the commits
remain checked out; fix the problem and rerun. This runs Home Manager only,
not a Mac system rebuild or a forced Compose restart.
