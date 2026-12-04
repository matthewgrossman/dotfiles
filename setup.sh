#!/usr/bin/env bash
# Set up this machine with its OS's script; arguments pass through.
#   ~/dotfiles/setup.sh                                    # personal Mac
#   ~/dotfiles/setup.sh ~/dev/workfiles/nix-darwin#work    # another Mac
#   ~/dotfiles/setup.sh ~/somewhere#my-host                # Linux
set -euo pipefail

dir=$(cd "$(dirname "$0")" && pwd)
case "$(uname -s)" in
    Darwin) exec "$dir/mac/setup.sh" "$@" ;;
    Linux) exec "$dir/linux/setup.sh" "$@" ;;
    *)
        echo "setup.sh: unsupported OS $(uname -s)" >&2
        exit 1
        ;;
esac
