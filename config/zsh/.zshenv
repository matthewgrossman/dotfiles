export ZDOTDIR=${ZDOTDIR:-$HOME/.config/zsh}
export XDG_DATA_HOME=${XDG_DATA_HOME:="$HOME/.local/share"}
export XDG_CACHE_HOME=${XDG_CACHE_HOME:="$HOME/.cache"}
export XDG_CONFIG_HOME=${XDG_CONFIG_HOME:="$HOME/.config"}
export PI_CODING_AGENT_DIR=${PI_CODING_AGENT_DIR:="$XDG_CONFIG_HOME/pi"}
# Terminals like Herdr don't set a locale, and without UTF-8 zsh rejects the
# prompt's non-ASCII characters.
export LANG=${LANG:-C.UTF-8}
# Home Manager's session variables and extra PATH entries (home.sessionPath),
# from standalone Home Manager or nix-darwin's per-user profile.
for _hm in "$HOME/.nix-profile" "/etc/profiles/per-user/$USER"; do
    [[ -r "$_hm/etc/profile.d/hm-session-vars.sh" ]] && source "$_hm/etc/profile.d/hm-session-vars.sh" && break
done
unset _hm
[[ -f "$HOME/.cargo/env" ]] && source "$HOME/.cargo/env"

# Rust build caching: share sccache entries across OpenShell worktrees and keep
# dev target/ dirs small (debug info is most of their size).
export SCCACHE_DIR=${SCCACHE_DIR:="$XDG_CACHE_HOME/openshell/sccache"}
export CARGO_PROFILE_DEV_DEBUG=${CARGO_PROFILE_DEV_DEBUG:=line-tables-only}
