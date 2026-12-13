# Temporary handoff: migrate an existing machine to a named Nix target

Read [nix.md](nix.md) for the lasting design. This guide is for agents on
machines configured **before** the change. For a new machine use the README.

**Already migrated to a named host?** Named targets now select individual
features. The names haven't changed, but importing just `common` and a
platform no longer provides your shell config, development tools or agents.
Personal hosts already have the new imports in dotfiles: pull, check the
recorded target and use `renix` (`renix --system` for a full Mac rebuild).
For workfiles, check step 2 **before running ordinary `renix`**, even if the
recorded name is correct. An older host can evaluate successfully while
dropping its `renix` shell function, skills or services.
Until then, `renix --pinned` can use the previous compatible lock **with the
previous owning flake**. Don't mix revisions halfway through a port.

## Why this changed

On eq14, activating the generic personal Linux profile replaced the homelab
profile. `renix` then faithfully rebuilt the wrong target, leaving the Drive
mount and two timers without unit definitions. The fix is to give each machine
one explicit owner and derive its rebuild target from the host key. Linux and
Darwin are now shared modules. Personal hosts live in dotfiles; workfiles and
homelab are siblings that add their own settings to the same base.

## 1. Identify this machine before switching

```sh
cat "${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/flake"
uname -sm
git -C ~/dotfiles status --short
```

Check the owning checkout's `flake.nix`, README and local changes too. The
recorded target is evidence, not proof of ownership. Confirm the machine's
role and architecture; ask if unclear. A Linux work machine must not become
the personal desktop. Preserve local edits when bringing checkouts up to date.

| Previous target | Destination | Status at handoff |
|---|---|---|
| `~/dotfiles#linux` | `~/dotfiles#desktop` | Personal x86_64 Linux profile defined |
| `~/dotfiles#darwin` | `~/dotfiles#macbook` | Personal Apple Silicon profile defined |
| `~/homelab#mg@eq14` | `~/homelab#eq14` | Already switched and verified on eq14 |
| `~/dev/workfiles#linux` or `#darwin` | `~/dev/workfiles#<machine>` | Inspect workfiles on a work host; names not assigned here |

If the correct named target is recorded and the imports below are in place,
skip to verification. If a
different machine shared a generic profile, give it its own key. Don't assume
that every machine of the same architecture should use the first named host.

## 2. Workfiles only: port the owning flake if needed

Workfiles wasn't available on eq14. Check whether another agent has already
ported it before editing. Coordinate names across work machines and keep
existing profiles usable until their replacements are ready.

1. Compare the old outputs and modules with `~/dotfiles/flake.nix` and the
   example in [nix.md](nix.md). Preserve work-specific modules, inputs, user,
   home directory, architecture, state versions and any special arguments.
2. Bind `outputs = inputs@{ dotfiles, ... }: ...`. Pass `inherit inputs;`,
   `repo = "dev/workfiles";` and `hosts` to `dotfiles.lib.mkLinuxHosts` or
   `dotfiles.lib.mkDarwinHosts`. The old builder-level `modules` argument is
   gone. Register `hosts.<machine>` with `system` and `module`. Each host is
   a `{ dotfiles, inputs, ... }:` module in `nix/hosts/`. Move shared work
   additions to `nix/modules/` and import them from the relevant hosts.
   - Both platforms: keep `common`, `shell`, `development`, `operations` and
     `agents` from `dotfiles.homeManagerModules` to match the previous full
     environment. `shell` provides `renix`; `agents` provides `agentSkills` and
     the `externalTools` options. Preserve work-specific overrides and links.
   - Linux: also import `linux` and `linuxTerminals`, as in
     [desktop](nix/hosts/desktop.nix).
   - Mac: put the user modules under `home-manager.users.<user>.imports`.
     Import `default`, `preferences`, `terminals` and `apps` from
     `dotfiles.darwinModules` at system level, as in [macbook](nix/hosts/macbook.nix).
     Provide `inputs.nix-darwin`. The builder integrates Home Manager.
   - For work-only functionality use ordinary imports from `../modules/`.
     Keep each feature's installs, links and platform variants together.
   - Remove manual `dotfiles/flake` settings for converted hosts. Update any
     direct references to moved module files. Track new files with `git add`.
3. Once the builders are published in dotfiles, run `nix flake update dotfiles`
   from workfiles. Review the lock diff and verify the new output with the
   locked input. For local evaluation before publication, pass
   `--override-input dotfiles "git+file://$HOME/dotfiles" --no-write-lock-file`
   to `nix eval`. A local override alone won't make pinned bootstrap work.
4. Run both [lightweight checks](nix.md#lightweight-check) in workfiles.
   Compare the selected packages, links and services with the old profile.
   If the recorded target already matches, use `renix` (Mac: `renix --system`)
   and skip the one-time target change below.
5. Document the real names and setup commands in workfiles. Report any
   remaining hosts or builder incompatibilities rather than dropping settings.

## 3. Switch this machine once

`renix` still reads the old name. Don't edit its generated file or rerun
bootstrap. Set `target` to **one** confirmed destination, for example
`target="$HOME/dotfiles#desktop"` or `target="$HOME/dotfiles#macbook"`.
For work, use the actual workfiles target with its updated lock.

**Linux** (standalone Home Manager):

```sh
nix build --no-link "${target%%#*}#homeConfigurations.\"${target#*#}\".activationPackage" &&
  home-manager switch --flake "$target"
```

**macOS** (full nix-darwin switch; the user may need to run the sudo step):

```sh
nix build --no-link "${target%%#*}#darwinConfigurations.\"${target#*#}\".system" &&
  sudo -H darwin-rebuild switch --flake "$target"
```

Stop if the build fails. Resolve the error in the owning checkout before
switching. Don't fall back to a personal target to get a successful build.

## 4. Verify and report back

Open a fresh login shell. Check the recorded path again and run `renix`.
The `renix: building` line must name the same checkout and machine. Verify
the host-specific tools and services survived; on Linux check `systemctl
--user --failed`. Report the old and new target, what was activated, and any
steps still requiring the user. Use `renix` for future changes.

## Retire this guide

Homelab has adopted the shared builders; the temporary fallback is gone.
Once all existing machines are verified and the downstream locks use the
explicit-import builders, remove obsolete aliases, this file and its README link. Keep
the lasting conventions in `nix.md`.
