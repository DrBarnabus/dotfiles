alias grep='grep --color'
alias rgi='rg -i'
alias rgf='rg -l'
alias rga='rg -uu'

# Interactive shells only: eza reads a path list from stdin when stdin is not a
# TTY, so it hangs under tool runners (e.g. Claude Code) that leave stdin open,
# and bat renders flags such as `cat -A` differently.
case $- in
  *i*)
    alias cat='bat --paging=never'
    alias ls='eza --color=auto --icons=auto --group-directories-first'
    alias ll='eza --color=auto --icons=auto --group-directories-first -lh --git'
    alias tree='eza --color=auto --icons=auto --group-directories-first --tree'
    ;;
esac

alias vim='nvim'
