# Optional global alias & variable files (safe to leave if files don't exist)
[[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/shell/alias" ]] && source "${XDG_CONFIG_HOME:-$HOME/.config}/shell/alias"
[[ -f "${XDG_CONFIG_HOME:-$HOME/.config}/shell/vars" ]] && source "${XDG_CONFIG_HOME:-$HOME/.config}/shell/vars"

# Completion menu module (compinit already runs via NixOS)
zmodload zsh/complist

autoload -Uz tetriscurses
alias tetris='tetriscurses'
alias nrs='sudo nixos-rebuild switch'

# Populate LS_COLORS if unset so completion menus are colored
if [[ -z "$LS_COLORS" ]] && (( $+commands[dircolors] )); then
  eval "$(dircolors -b)"
fi

# Completion styling
zstyle ':completion:*' menu select
zstyle ':completion:*' special-dirs true
zstyle ':completion:*' list-colors ${(s.:.)LS_COLORS} ma=0\;33
zstyle ':completion:*' squeeze-slashes false

# Shell & history options
setopt share_history         # incremental write + live sharing across terminals
setopt hist_ignore_dups      # skip consecutive duplicate commands
setopt hist_ignore_space     # skip commands starting with a space
setopt auto_menu menu_complete
setopt autocd
setopt auto_param_slash
setopt no_case_glob no_case_match
setopt globdots
setopt extended_glob
setopt interactive_comments
unsetopt prompt_sp

# Disable Ctrl+S freeze only on interactive TTYs
[[ -t 0 ]] && stty stop undef

# fzf keybindings and completion
(( $+commands[fzf] )) && source <(fzf --zsh)

# Keybindings (Ctrl+J / Ctrl+K stay bound to history search)
bindkey "^a" beginning-of-line
bindkey "^e" end-of-line
bindkey "^H" backward-kill-word
bindkey "^J" history-search-forward
bindkey "^K" history-search-backward
bindkey "^R" fzf-history-widget

# Open fff with Ctrl+F and cd to last directory on exit (remove if unused)
openfff() {
  fff < $TTY
  local file="${XDG_CACHE_HOME:-$HOME/.cache}/fff/.fff_d"
  if [[ -r "$file" ]]; then
    local dir
    dir="$(<"$file")"
    [[ -d "$dir" ]] && cd "$dir"
  fi
  zle reset-prompt
}
zle -N openfff
bindkey '^f' openfff

# Open nmtui with Ctrl+N (remove if you don't use NetworkManager/nmtui)
openNmtui() {
  nmtui < $TTY
  zle reset-prompt
}
zle -N openNmtui
bindkey '^n' openNmtui

# Dynamic Nord prompt (%D updates on every prompt redraw)
PROMPT=$'\n%K{#2E3440}%F{#E5E9F0}%D{%_I:%M%P} %K{#3b4252}%F{#ECEFF4} %n %K{#4c566a} %~ %f%k ❯ '

# Banner & fastfetch (skip inside Neovim)
if [[ -z "$NVIM" ]]; then
  print -P "\n\x1b[38;5;137m\x1b[48;5;0m it's %D{%_I:%M%P} \x1b[38;5;180m\x1b[48;5;0m $(uptime -p | cut -c 4-) \x1b[38;5;223m\x1b[48;5;0m $(uname -r) \x1b[0m\n"
  (( $+commands[fastfetch] )) && fastfetch
fi
