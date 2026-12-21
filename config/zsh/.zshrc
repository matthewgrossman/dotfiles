#!/usr/bin/env zsh

# export KITTY_DEVELOP_FROM="$HOME/src/kitty"
export SHELL="$(which zsh)" # wtf??? wezterm????
# uncomment this and `zprof` at the bottom to profile zsh startup
# zmodload zsh/zprof

# put completions in .zfunc
fpath+="$HOME/.zfunc"
autoload -Uz compinit
for dump in ~/.zcompdump(N.mh+24); do
  compinit
done
compinit -C

if [[ "$(uname)" == "Linux" ]]; then
    # linux via `apt`
    HOMEBREW_PREFIX="/usr"
    [[ -x /home/linuxbrew/.linuxbrew/bin/brew ]] && eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"
    alias ls='ls --color=auto'
    if [[ -n "WSL_DISTRO_NAME" ]]; then
        source $XDG_CONFIG_HOME/zsh/wsl.zsh
    fi
else
    # macs
    HOMEBREW_PREFIX="/opt/homebrew"
fi

export SCCACHE_DIR="${XDG_CACHE_HOME:-$HOME/.cache}/sccache"
mkdir -p "$SCCACHE_DIR"

export WORDCHARS=${WORDCHARS/\/}
# export PYTHONBREAKPOINT="ipdb.set_trace"
export PYTHONBREAKPOINT=pdbp.set_trace
export GOPATH=$HOME/dev
# mkcert issues certificates from my homelab CA (see the dotfiles README)
export CAROOT="$HOME/dev/certs"

# only modify PATH if we aren't in a nvim subshell
if [ -z "$NVIM" ]; then
    export PATH="$PATH:/opt/homebrew/bin:/opt/homebrew/sbin"
    export PATH="/usr/local/sbin:$PATH"
    export PATH="$HOME/.krew/bin:$PATH"
    export PATH="$HOME/.cargo/bin:$PATH"
    export PATH="$HOME/.local/bin:$PATH"
    export PATH="$GOPATH/bin:$PATH"
    export PATH="$HOME/bin:$PATH"
    export PATH="/usr/local/opt/llvm/bin:$PATH"
    # Keep Nix profiles and OpenCode ahead of Homebrew/system bins.
    for _p in "/nix/var/nix/profiles/default/bin" "/run/current-system/sw/bin" "$HOME/.nix-profile/bin" "/etc/profiles/per-user/$USER/bin" "$HOME/.opencode/bin"; do
        [[ -d "$_p" ]] && export PATH="$_p:$PATH"
    done
    unset _p

    # when in nvim, VISUAL is overriden by nvr instead
    export VISUAL="$(which nvim)"
fi

if command -v mise >/dev/null 2>&1; then
    eval "$(mise activate zsh)"
fi

if command -v direnv > /dev/null; then
    eval "$(direnv hook zsh)"
fi

HISTSIZE=10000000
SAVEHIST=10000000
export HISTFILE="$ZDOTDIR/zsh_history"

# Backup history every 10 minutes, keep last 3 days
backup_stamp="$(date +%Y%m%d%H)$((10#$(date +%M) / 10))"
if [[ ! -f "$ZDOTDIR/zsh_history.backup.$backup_stamp" ]]; then
    cp "$ZDOTDIR/zsh_history" "$ZDOTDIR/zsh_history.backup.$backup_stamp" 2>/dev/null
    find "$ZDOTDIR" -name "zsh_history.backup.*" -mtime +3 -delete 2>/dev/null &!
fi

# Keep history append-only across concurrent shells.
setopt APPEND_HISTORY
setopt INC_APPEND_HISTORY
setopt HIST_FCNTL_LOCK
setopt HIST_EXPIRE_DUPS_FIRST
setopt HIST_IGNORE_DUPS
setopt HIST_FIND_NO_DUPS

setopt autocd
setopt CLOBBER
# Plannotator in this terminal through terminal-browser. You're back at the
# shell when the session ends (Send Feedback, Approve, Close) or you quit the
# browser. In herdr-app the feedback goes to the agent in this tab with
# `hc send`; otherwise it's printed and copied to the clipboard.
#   pn                  review this branch's changes (what its PR shows)
#   pn plan.md | dir/   annotate documents
#   pn <PR URL>         review a pull request
#   pn review|annotate|last ...   any plannotator command
pn() {
  if (( $# == 0 )); then set -- review
  elif [[ $1 == (review|annotate|last) ]]; then :
  elif [[ $1 == http*/(pull|pulls|merge_requests|pull-requests)/* ]]; then set -- review "$@"
  else set -- annotate "$@"
  fi

  local tmp=$(mktemp -d) url session watcher
  PLANNOTATOR_BROWSER=none plannotator "$@" >$tmp/out 2>$tmp/err &!
  session=$!
  repeat 100; do
    url=$(grep -o -m1 'http://[^ ]*' $tmp/err)
    [[ -n $url ]] || ! kill -0 $session 2>/dev/null && break
    sleep 0.2
  done
  if [[ -z $url ]]; then cat $tmp/err >&2; kill $session 2>/dev/null; rm -rf $tmp; return 1; fi

  # Quit the browser when the session ends.
  { while kill -0 $session 2>/dev/null; do sleep 0.5; done
    pkill -P $$ -f 'terminal-browser' } &!
  watcher=$!
  terminal-browser open $url
  kill $session $watcher 2>/dev/null

  local feedback=$(<$tmp/out) agent
  rm -rf $tmp
  # Nothing to pass on when the session ended without notes.
  [[ -n ${feedback//[[:space:]]/} && $feedback != *"has no feedback"* ]] || return 0
  if [[ -n $HC_TERMINAL_ID ]]; then
    agent=$(herdr-app ls | jq -r --arg t $HC_TERMINAL_ID '.spaces[].tabs[]
      | select(any(.terminals[]; .terminal == $t))
      | [.terminals[] | select(.terminal != $t and .app != null)][0].terminal // empty')
  fi
  if [[ -n $agent ]]; then
    # hc send waits until the agent can take a message, so don't hold the shell.
    { hc send $agent $feedback >/dev/null 2>&1 ||
      { print -rn -- $feedback | pbcopy; print "plannotator: couldn't send to $agent; copied to the clipboard"; } } &!
    print "plannotator: sending feedback to $agent"
  else
    print -r -- $feedback
    print -rn -- $feedback | pbcopy && print "plannotator: feedback copied to the clipboard"
  fi
}

# Open Neovim straight into a review.nvim/codediff review (<leader>rs sends it
# to this tab's agent):
#   rv                  this branch plus uncommitted work, against the PR base
#   rv branch|commits   review.nvim's other scopes; plain `rv .` = working tree
rv() {
  case $1 in
    '') nvim +CodeDiffPR ;;
    .) nvim +Review ;;
    *) nvim "+Review $*" ;;
  esac
}

# Import history from a file into this shell without rewriting HISTFILE.
histload() {
  local source_file="${1:-$HISTFILE}"
  fc -RI "$source_file"
}

# Dump this shell's in-memory history to a separate file by default.
histdump() {
  local target="${1:-$ZDOTDIR/zsh_history.dump.$(date +%Y%m%d%H%M%S)}"
  fc -W "$target"
  print -r -- "$target"
}

# Replace the main history file with a known-good backup, keeping a rollback copy.
histrestoremain() {
  local source_file="$1"
  if [[ -z "$source_file" ]]; then
    print -u2 -- "usage: histrestoremain <history-file>"
    return 1
  fi

  local rollback="$ZDOTDIR/zsh_history.backup.$(date +%Y%m%d%H%M%S).pre_restore"
  histdump >/dev/null || return 1
  cp "$HISTFILE" "$rollback" || return 1
  cp "$source_file" "$HISTFILE" || return 1
  fc -p "$HISTFILE" "$HISTSIZE" "$SAVEHIST"
  fc -R "$HISTFILE"
  print -r -- "restored $HISTFILE from $source_file"
  print -r -- "rollback saved to $rollback"
}
bindkey -e

# Word navigation for terminals that preserve Alt-arrow sequences.
bindkey -M emacs '^[[1;3D' backward-word
bindkey -M emacs '^[[1;3C' forward-word

source <(fzf --zsh)

if [ -d "$HOME/.kube"  ]; then
    kubeconfigs=$(find "$HOME/.kube" -maxdepth 1 -type f | paste -sd ':' -)
    export KUBECONFIG="$KUBECONFIG:$kubeconfigs"
fi

export RIPGREP_CONFIG_PATH="$XDG_CONFIG_HOME/ripgrep/ripgreprc"
export LLM_USER_PATH="$XDG_CONFIG_HOME/io.datasette.llm"

. $XDG_CONFIG_HOME/zsh/theme.sh
. $XDG_CONFIG_HOME/zsh/functions.sh

export FZF_DEFAULT_OPTS="--ansi --no-height"
export FZF_DEFAULT_COMMAND='rg --files --hidden'
export FZF_CTRL_T_DIR_COMMAND=""
# Include gitignored files (e.g. tmp/ written by agents), but skip .git internals
export FZF_CTRL_T_COMMAND="rg --files --hidden --no-ignore-vcs -g '!.git/'"
export FZF_CTRL_T_OPTS="--preview 'bat --color=always {}'"
# eval "$(atuin init zsh --disable-ctrl-r)"  # Use atuin for history recording only
# source "$HOME/dotfiles/config/zsh/fzf-atuin.zsh"  # Custom fzf+atuin ctrl-r
# ctrl-y in history search copies command to clipboard
# awk removes leading tabs from continuation lines (fzf adds them for display)
export FZF_CTRL_R_OPTS="--bind 'ctrl-y:execute-silent(echo -n {2..} | awk \"NR>1{sub(/^\t/,\\\"\\\")}1\" | pbcopy)+abort'"

# Wrap fzf-history-widget to fix bracketed paste after fzf exits
fzf-history-widget-wrapper() {
  fzf-history-widget
  printf '\e[?2004h'
}
zle -N fzf-history-widget-wrapper
bindkey -M emacs '^R' fzf-history-widget-wrapper

shift-enter-newline() {
  LBUFFER+=$'\n'
}
zle -N shift-enter-newline
bindkey -M emacs '^[[13;2u' shift-enter-newline   # CSI u (Zed/Alacritty)
bindkey -M emacs '^[[27;2;13~' shift-enter-newline  # fixterms (Ghostty)

export DISABLE_AUTOUPDATER=1

# work configuration
[[ -f ~/dev/workfiles/workfiles.sh ]] && source ~/dev/workfiles/workfiles.sh
for _plugin in \
    "zsh-autosuggestions/zsh-autosuggestions.zsh" \
    "zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"; do
    for _dir in \
        "/etc/profiles/per-user/$USER/share" \
        "$HOME/.nix-profile/share" \
        "/run/current-system/sw/share" \
        "${HOMEBREW_PREFIX}/share"; do
        if [[ -r "$_dir/$_plugin" ]]; then
            source "$_dir/$_plugin"
            break
        fi
    done
done
unset _plugin _dir
# zprof

if command -v wt >/dev/null 2>&1; then eval "$(command wt config shell init zsh)"; fi

# bun global installs
export PATH="$HOME/.bun/bin:$PATH"

# Rex puts its own bin first in each terminal it opens, but nix-darwin and the
# lines above reorder PATH; keep the rex that matches the server first. Last on purpose.
if [ -n "$REX_BIN_DIR" ]; then
    export PATH="$REX_BIN_DIR:$PATH"
fi
