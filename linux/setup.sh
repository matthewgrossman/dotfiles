#!/usr/bin/env bash
# Set up a Linux machine: install Determinate Nix if missing, activate
# standalone Home Manager, and make its zsh the login shell. Takes the flake to
# activate; defaults to this repo's personal Linux machine. Safe to re-run.
# Afterwards, rebuild with `renix`.
#   ~/dotfiles/linux/setup.sh
#   ~/dotfiles/linux/setup.sh ~/dev/workfiles/nix#linux
set -euo pipefail

flake="${1:-$HOME/dotfiles#linux}"
if [[ "$flake" != *#* ]]; then
    echo "usage: $0 [FLAKE#CONFIG]" >&2
    exit 2
fi

if [[ ! -x /nix/var/nix/profiles/default/bin/nix ]]; then
    curl -fsSL https://install.determinate.systems/nix | sh -s -- install
fi
# A fresh install, or a non-interactive shell, may not have Nix on PATH yet;
# home-manager calls it too.
export PATH="/nix/var/nix/profiles/default/bin:$PATH"

# Use the home-manager pinned by the flake's lock file, not whatever is on PATH.
generation=$(nix build --no-link --print-out-paths \
    "${flake%%#*}#homeConfigurations.\"${flake#*#}\".activationPackage")
# A fresh Nix install hasn't created the per-user profile directory yet.
mkdir -p "${XDG_STATE_HOME:-$HOME/.local/state}/nix/profiles"
"$generation/home-path/bin/home-manager" switch -b before-home-manager --flake "$flake"

zsh="$HOME/.nix-profile/bin/zsh"
if [[ -x "$zsh" && "$(getent passwd "$USER" | cut -d: -f7)" != "$zsh" ]]; then
    grep -qxF "$zsh" /etc/shells || echo "$zsh" | sudo tee -a /etc/shells >/dev/null
    sudo chsh -s "$zsh" "$USER"
fi
