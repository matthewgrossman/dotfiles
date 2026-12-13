# Applying changes

Before changing Nix, bootstrap or `renix`, read [nix.md](nix.md) for the
named-machine model and the boundary between dotfiles, workfiles and homelab.

After a change, tell the user what (if anything) they need to run:

| Change | Run |
|---|---|
| Edit an existing file under `config/` | Nothing; the files are symlinked |
| Add, remove or rename a file under `config/`, or a skill under `skills/` | `git add` it, then `renix` |
| Edit an existing skill under `skills/` | Nothing; skills are symlinked |
| Third-party skill (`nix/modules/third-party-skills.nix`, inputs in `flake.nix`) | `renix` |
| CLI package (`home.packages`), `externalTools`, other Home Manager settings in `nix/` | `renix` |
| Homebrew cask or brew, macOS defaults, other nix-darwin settings (`nix/modules/darwin.nix` outside the `home-manager` block) | `renix --system` (asks for sudo) |

- `renix` builds from the local checkout, uncommitted changes included, but Nix
  only sees files git tracks, so new files need `git add` first.
- On Linux there is no `--system`; `renix` covers everything.
- Work machines and homelab nodes layer `~/dev/workfiles` or `~/homelab` on top of this repo and build it
  against the local `~/dotfiles` too. `renix --pinned` uses the dotfiles commit
  in the owning repo's lock instead. Other machines get changes after a push, a
  `git pull`, and `renix`.
