#!/usr/bin/env bash
# First nix-darwin activation, after ./bootstrap.sh. Takes the flake to build;
# defaults to this repo's personal Mac. Afterwards, rebuild with `renix`.
#   ~/dotfiles/mac/setup.sh
#   ~/dotfiles/mac/setup.sh ~/dev/workfiles/nix-darwin#work
set -euo pipefail

flake="${1:-$HOME/dotfiles#mac}"
if [[ "$flake" != *#* ]]; then
    echo "usage: $0 [FLAKE#CONFIG]" >&2
    exit 2
fi

# Use the darwin-rebuild pinned by the flake's lock file, not whatever is on PATH.
system=$(nix build --no-link --print-out-paths \
    "${flake%%#*}#darwinConfigurations.\"${flake#*#}\".system")
sudo -H "$system/sw/bin/darwin-rebuild" switch --flake "$flake"
