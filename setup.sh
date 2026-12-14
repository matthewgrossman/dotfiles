#!/usr/bin/env bash
# Bootstrap one named machine. Use `renix` for subsequent rebuilds.
set -euo pipefail

if [[ $# != 1 || ! ${1:-} =~ ^([^#]+)#([a-zA-Z0-9_][a-zA-Z0-9_.-]*)$ ]]; then
    echo "usage: $0 /path/to/checkout#machine" >&2
    exit 2
fi
repo=${BASH_REMATCH[1]}
host=${BASH_REMATCH[2]}
if [[ ! -f "$repo/flake.nix" ]]; then
    echo "setup.sh: missing $repo/flake.nix" >&2
    exit 2
fi

os=$(uname -s)
case "$os" in
    Darwin)
        # nix-darwin manages casks but can't install Homebrew itself.
        if [[ ! -x /opt/homebrew/bin/brew && ! -x /usr/local/bin/brew ]]; then
            /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
        fi
        ;;
    Linux) ;;
    *)
        echo "setup.sh: unsupported OS $os" >&2
        exit 1
        ;;
esac

if [[ ! -x /nix/var/nix/profiles/default/bin/nix ]]; then
    curl -fsSL https://install.determinate.systems/nix | sh -s -- install
fi
export PATH="/nix/var/nix/profiles/default/bin:$PATH"

# Bootstrap with the tooling pinned by the owning checkout's lock file.
if [[ $os == Darwin ]]; then
    system=$(nix build --no-link --print-out-paths \
        "$repo#darwinConfigurations.\"$host\".system")
    exec sudo -H "$system/sw/bin/darwin-rebuild" switch --flake "$1"
fi

generation=$(nix build --no-link --print-out-paths \
    "$repo#homeConfigurations.\"$host\".activationPackage")

# Start user services at boot and keep them running after SSH logout.
if [[ -d /run/systemd/system ]] && command -v loginctl >/dev/null &&
    [[ $(loginctl show-user "$UID" -p Linger --value) != yes ]]; then
    sudo loginctl enable-linger "$UID"
fi

mkdir -p "${XDG_STATE_HOME:-$HOME/.local/state}/nix/profiles"
"$generation/home-path/bin/home-manager" switch -b before-home-manager --flake "$1"

zsh="$HOME/.nix-profile/bin/zsh"
if [[ -x "$zsh" && "$(getent passwd "$USER" | cut -d: -f7)" != "$zsh" ]]; then
    grep -qxF "$zsh" /etc/shells || echo "$zsh" | sudo tee -a /etc/shells >/dev/null
    sudo chsh -s "$zsh" "$USER"
fi
