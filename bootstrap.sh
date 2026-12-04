#!/usr/bin/env bash
# Install the prerequisites the Nix setups can't install themselves: Homebrew
# (macOS only; nix-darwin manages casks and Mac App Store apps through it) and
# Determinate Nix. Safe to re-run; anything already installed is skipped.
set -euo pipefail

if [[ "$(uname -s)" == Darwin ]]; then
    if [[ -x /opt/homebrew/bin/brew || -x /usr/local/bin/brew ]]; then
        echo "Homebrew is already installed"
    else
        /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
    fi
fi

if command -v nix >/dev/null 2>&1 || [[ -x /nix/var/nix/profiles/default/bin/nix ]]; then
    echo "Nix is already installed"
else
    curl -fsSL https://install.determinate.systems/nix | sh -s -- install
fi

echo "Done. Open a new terminal so nix is on PATH, then run this machine's setup command."
