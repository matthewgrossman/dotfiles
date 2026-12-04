#!/usr/bin/env bash
# Set up a Linux machine: install Determinate Nix if missing, then activate
# standalone Home Manager from the given flake's homeConfigurations entry. That
# config imports this repo's homeManagerModules.default and sets
# xdg.configFile."dotfiles/flake".text to its own flake for `renix`.
# Safe to re-run. Afterwards, rebuild with `renix`.
#   ~/dotfiles/linux/setup.sh ~/somewhere#my-host
set -euo pipefail

flake="${1:-}"
if [[ "$flake" != *#* ]]; then
    echo "usage: $0 FLAKE#CONFIG" >&2
    exit 2
fi

# Called by full path because a fresh install isn't on this shell's PATH yet.
nix=/nix/var/nix/profiles/default/bin/nix
if [[ ! -x "$nix" ]]; then
    curl -fsSL https://install.determinate.systems/nix | sh -s -- install
fi

# Use the home-manager pinned by the flake's lock file, not whatever is on PATH.
generation=$("$nix" build --no-link --print-out-paths \
    "${flake%%#*}#homeConfigurations.\"${flake#*#}\".activationPackage")
"$generation/home-path/bin/home-manager" switch -b before-home-manager --flake "$flake"
