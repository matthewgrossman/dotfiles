#!/usr/bin/env bash
# Sent by `renix HOST` over SSH. Only update the destination's own checkouts.
set -euo pipefail

die() { echo "renix: $*" >&2; exit 1; }

file="${XDG_CONFIG_HOME:-$HOME/.config}/dotfiles/flake"
[[ -r $file ]] || die "missing $file; bootstrap this machine with setup.sh first"
flake=$(<"$file")
[[ $flake == "$HOME/"*#?* ]] || die "invalid target in $file"
owner=${flake%%#*}
repos=("$HOME/dotfiles")
[[ $owner == "$HOME/dotfiles" ]] || repos+=("$owner")

export PATH="$HOME/.nix-profile/bin:/nix/var/nix/profiles/default/bin:/run/current-system/sw/bin:$PATH"
export GIT_TERMINAL_PROMPT=0
echo "renix: updating $flake" >&2

check_clean() {
    local changes
    changes=$(git status --porcelain --untracked-files=normal --ignore-submodules=none)
    if [[ -n $changes ]]; then
        echo "$changes" >&2
        die "$PWD has local changes; resolve them on the host first"
    fi
}

# Check both repos before advancing either. Fetching changes refs, not files.
for i in "${!repos[@]}"; do
    cd "${repos[i]}"
    [[ -f flake.nix && -e .git ]] || die "$PWD is not a flake checkout"
    check_clean
    branches[i]=$(git symbolic-ref --quiet --short HEAD) || die "$PWD has a detached HEAD"
    upstream=$(git rev-parse --abbrev-ref --symbolic-full-name '@{upstream}') || die "$PWD has no upstream"
    [[ $upstream == "origin/${branches[i]}" ]] || die "$PWD expects a matching branch on origin, found $upstream"
    git fetch --no-tags origin "refs/heads/${branches[i]}"
    targets[i]=$(git rev-parse FETCH_HEAD)
    git merge-base --is-ancestor HEAD "${targets[i]}" || die "$PWD has local-only commits or diverged from $upstream"
done

for i in "${!repos[@]}"; do
    cd "${repos[i]}"
    [[ $(git symbolic-ref --quiet --short HEAD) == "${branches[i]}" ]] || die "$PWD changed branches during update"
    check_clean
    git merge --ff-only --no-autostash --no-overwrite-ignore "${targets[i]}"
done

# Load the just-updated function without running the interactive shell setup.
cd "$HOME"
exec zsh -lc 'source "$HOME/dotfiles/config/zsh/functions.sh" && renix'
