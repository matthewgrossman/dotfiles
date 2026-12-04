#!/usr/bin/env bash
# Set up a Linux machine: install Determinate Nix if missing, activate
# standalone Home Manager, and make its zsh the login shell. Takes the flake to
# activate; defaults to this repo's entry for $USER (see flake.nix). Safe to
# re-run. Afterwards, rebuild with `renix`.
#   ~/dotfiles/linux/setup.sh
#   ~/dotfiles/linux/setup.sh ~/somewhere#my-host
set -euo pipefail

flake="${1:-$HOME/dotfiles#$USER}"
if [[ "$flake" != *#* ]]; then
    echo "usage: $0 [FLAKE#CONFIG]" >&2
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
# A fresh Nix install hasn't created the per-user profile directory yet.
mkdir -p "${XDG_STATE_HOME:-$HOME/.local/state}/nix/profiles"
"$generation/home-path/bin/home-manager" switch -b before-home-manager --flake "$flake"

zsh="$HOME/.nix-profile/bin/zsh"
if [[ -x "$zsh" && "$(getent passwd "$USER" | cut -d: -f7)" != "$zsh" ]]; then
    grep -qxF "$zsh" /etc/shells || echo "$zsh" | sudo tee -a /etc/shells >/dev/null
    sudo chsh -s "$zsh" "$USER"
fi
