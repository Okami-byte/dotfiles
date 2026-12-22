#  █████╗ ██╗     ██╗ █████╗ ███████╗
# ██╔══██╗██║     ██║██╔══██╗██╔════╝
# ███████║██║     ██║███████║███████╗
# ██╔══██║██║     ██║██╔══██║╚════██║
# ██║  ██║███████╗██║██║  ██║███████║
# ╚═╝  ╚═╝╚══════╝╚═╝╚═╝  ╚═╝╚══════╝
# A simple wrapper for the function builtin, which creates a function wrapping a command
# https://fishshell.com/docs/current/cmds/alias.html

alias ll="eza -l --icons --git "
alias ls="eza -lh --group-directories-first --git --icons=auto --ignore-glob=OrbStack"
alias la="ls -a"
alias lt="eza --tree --level=2 --long --icons --git"
alias lta="lt -a"
alias ff="fzf --preview 'bat --style=numbers --color=always {}'"
alias vimm="vim"
alias v="$EDITOR"
alias cat="bat"
alias py="python3"
alias pythong="python3"
alias tf="terraform"
alias rm="trash"
alias ping="ping -c 3"
alias cp="cp -iv"
alias mv="mv -iv"
alias stat="stat -x"
alias grep="rg --color=always"
alias fabric='fabric-ai'
alias ip='ip --color=always'
alias ss='ss --color=always'
alias k='kubectl'
alias sv="fd --type f --hidden --exclude .git | fzf-tmux -p --reverse | xargs nvim"

# Dirs
alias ..="cd .."
alias ...="cd ../.."
alias ....="cd ../../.."
alias .....="cd ../../../.."
alias ......="cd ../../../../.."
