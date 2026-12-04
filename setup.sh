#!/usr/bin/env bash
# Set up this machine with its OS's script; arguments pass through.
#   ~/dotfiles/setup.sh                              # personal Mac or Linux
#   ~/dotfiles/setup.sh ~/dev/workfiles/nix#darwin   # work Mac
#   ~/dotfiles/setup.sh ~/dev/workfiles/nix#linux    # work Linux
set -euo pipefail

dir=$(cd "$(dirname "$0")" && pwd)
case "$(uname -s)" in
    Darwin) exec "$dir/darwin/setup.sh" "$@" ;;
    Linux) exec "$dir/linux/setup.sh" "$@" ;;
    *)
        echo "setup.sh: unsupported OS $(uname -s)" >&2
        exit 1
        ;;
esac
