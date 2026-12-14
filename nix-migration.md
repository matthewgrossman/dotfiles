# Temporary handoff: migrating existing machines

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

Workfiles wasn't available on eq14. Keep the old owning flake and lock together
for `renix --pinned` until the port is ready. Preserve users, state versions,
architectures, inputs, work-only settings and overrides.

1. Follow `nix.md` for the builders. Use `repo = "dev/workfiles"`, pass
   `inherit inputs;`, and register each host with `system` and `module`.
   Remove builder-level `modules` and manual `dotfiles/flake` settings.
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
4. Track new files, run `nix flake update dotfiles` in workfiles, review the
   lock diff and run both [checks](nix.md#check-and-apply). Compare packages,
   links and services before switching. Document the real bootstrap commands.

For renamed targets set `target` to the confirmed absolute `checkout#machine`.
Use `home-manager switch --flake "$target"` on Linux or
`sudo -H darwin-rebuild switch --flake "$target"` on macOS. If the target
already matches, use `renix` (Mac: `renix --system`). In a fresh login shell,
verify `renix` selects the correct repo and machine. Check host-specific tools
and services and report anything still pending.

Delete this guide and its README link once all existing hosts have migrated.
