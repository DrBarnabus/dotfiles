source "$HOME/.config/shell/msys.sh"
[[ ${FPATH:-} == *\;* ]] && unset FPATH

source "$HOME/.config/shell/platform.sh"
source "$HOME/.config/shell/path.sh"
source "$HOME/.config/shell/aliases.sh"
source "$HOME/.config/shell/tools.sh"
