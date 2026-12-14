# Temporary handoff: migrating existing machines

## Start here on a work machine

**Pulling dotfiles gets you this guide, not a migrated workfiles checkout.**
Don't run ordinary `renix`, `renix HOST` or `setup.sh` until you've checked
the owning flake. `renix` normally overrides the workfiles pin with local
dotfiles. Old imports can fail or silently omit tools and skills.

```sh
git -C ~/dotfiles status -sb
git -C ~/dev/workfiles status -sb
cat "${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/flake"
uname -sm
```

On clean, expected branches, `git -C ~/dotfiles pull --ff-only` and
`git -C ~/dev/workfiles pull --ff-only`. Preserve local work. Check workfiles'
own agent instructions. If another machine already published the port, verify
it below instead of rewriting it. Workfiles was unavailable on eq14.

**Agent handoff:** Read this guide and `~/dotfiles/nix.md`. Audit the actual
work MacBook and VPS targets in `~/dev/workfiles`. Port only what's missing,
preserve work-specific settings, test both inputs, and activate only on this
machine. Ask about ambiguous host names. Report the recorded target, checks,
any required sudo command and what still needs testing on the other host.

## Which repo owns the machine?

Read [nix.md](nix.md) first. On eq14, activating a generic Linux configuration
once removed the node's systemd units and made `renix` keep rebuilding the
wrong configuration. Each machine now has a named target in its owning repo.

Before switching, read `cat "${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/flake"`,
check local edits and confirm which machine you're on. The recorded target
may be stale. Preserve local changes when pulling the relevant repos.

- **Personal MacBook:** dotfiles owns `#macbook`. If already named, pull and
  run `renix --system`. For the old `#darwin` target, switch explicitly once:
  `sudo -H darwin-rebuild switch --flake ~/dotfiles#macbook`.
- **Homelab:** eq14 has already moved to `~/homelab#eq14`. Pull both repos
  together. For the Pi, confirm 64-bit Ubuntu and follow the homelab README
  for `~/homelab#rpi4agoura`. Neither `#linux` nor `#desktop` is a dotfiles deployment.
- **Work VPS and work MacBook:** use `~/dev/workfiles`. Check the actual
  names and current migration status there. Don't activate personal targets.

## Workfiles: update imports before running ordinary `renix`

If you only pulled dotfiles and the recorded workfiles target and lock are
still valid, `renix --pinned` uses that older input. It won't restore a
removed target or undo changes to symlinked files. Preserve users, home paths,
state versions, architectures, inputs, work-only settings and overrides.

1. Follow `nix.md` for the builders. Use `repo = "dev/workfiles"`, pass
   `inherit inputs;`, and register each host with `system` and `module`.
   Remove builder-level `modules` and manual `dotfiles/flake` settings. Use
   the shared builders: they supply `dotfiles`, `inputs` and `hostSystem` to
   Home Manager. `development` needs these during import resolution.
2. In the work VPS host, import `dotfiles.homeManagerModules.linux` and
   `dotfiles.homeManagerModules.common` plus work modules. For the work Mac,
   import `dotfiles.darwinModules.default` and put `dotfiles.homeManagerModules.common`
   in the user's imports. See [macbook.nix](nix/hosts/macbook.nix) for wiring,
   not personal apps. Review shared Homebrew choices against work requirements.
3. Import `dotfiles.homeManagerModules.development` alongside `common` on
   development machines to keep toolchains, agents, skills and Linux terminal
   tools. Remove the old `shell`, `operations`, `agents`, `linuxTerminals` and
   Darwin `apps`, `preferences` and `terminals` imports. Remove any old
   development toggle: the import itself selects these tools.
4. If porting, track new files, run `nix flake update dotfiles` in workfiles,
   review the lock diff and document the real bootstrap commands. Keep the
   flake, host files and lock together when publishing for the other machine.

## Verify before switching

From `~/dev/workfiles`, run both [checks](nix.md#check-and-apply). Compare
packages, links and services with the existing deployment. List the actual
names for this OS, then set `host` to the confirmed key:

```sh
cd ~/dev/workfiles
case $(uname -s) in
  Darwin) output=darwinConfigurations ;;
  Linux)  output=homeConfigurations ;;
esac
nix eval --json --no-write-lock-file ".#$output" --apply builtins.attrNames
```

```sh
target="$HOME/dev/workfiles#${host:?set host to the work machine key first}"
root=".#$output.\"$host\""
userConfig="$root.config"
build="$root.activationPackage"
if [[ $output == darwinConfigurations ]]; then
  userConfig="$root.config.home-manager.users.\"$(id -un)\""
  build="$root.system"
fi
nix eval --raw --no-write-lock-file "$userConfig.xdg.configFile.\"dotfiles/flake\".text"
nix build --no-link --no-write-lock-file "$build"
nix build --no-link --no-write-lock-file --override-input dotfiles "git+file://$HOME/dotfiles" "$build"
```

Stop on any error or if the printed path isn't exactly `$target`. On a Mac,
review Homebrew changes before the full switch. Never use the personal Mac
target as a fallback.

For renamed targets set `target` to the confirmed absolute `checkout#machine`.
Use `home-manager switch --flake "$target"` on Linux or
`sudo -H darwin-rebuild switch --flake "$target"` on macOS. If the target
already matches, use `renix` (Mac: `renix --system`). In a fresh login shell,
verify `renix` selects the correct repo and machine. Check host-specific tools
and services and report anything still pending.

Delete this guide and its README link once all existing hosts have migrated.
