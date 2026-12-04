#!/usr/bin/env bash
# Set up a Mac: install Homebrew (nix-darwin manages casks and Mac App Store
# apps through it, but can't install it) and Determinate Nix if missing, then
# activate nix-darwin. Takes the flake to activate; defaults to this repo's
# personal Mac. Safe to re-run. Afterwards, rebuild with `renix`.
#   ~/dotfiles/darwin/setup.sh
#   ~/dotfiles/darwin/setup.sh ~/dev/workfiles/nix#darwin
set -euo pipefail

flake="${1:-$HOME/dotfiles#darwin}"
if [[ "$flake" != *#* ]]; then
    echo "usage: $0 [FLAKE#CONFIG]" >&2
    exit 2
fi

if [[ ! -x /opt/homebrew/bin/brew && ! -x /usr/local/bin/brew ]]; then
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

if [[ ! -x /nix/var/nix/profiles/default/bin/nix ]]; then
    curl -fsSL https://install.determinate.systems/nix | sh -s -- install
fi
# A fresh install, or a non-interactive shell, may not have Nix on PATH yet;
# darwin-rebuild calls it too.
export PATH="/nix/var/nix/profiles/default/bin:$PATH"

# Use the darwin-rebuild pinned by the flake's lock file, not whatever is on PATH.
system=$(nix build --no-link --print-out-paths \
    "${flake%%#*}#darwinConfigurations.\"${flake#*#}\".system")
sudo -H "$system/sw/bin/darwin-rebuild" switch --flake "$flake"
