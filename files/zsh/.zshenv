# herdr-core starts zsh.exe directly, without Git Bash's wrapper or .bashrc.
if [[ -z $MSYSTEM ]]; then
  for m in UCRT64 MINGW64; do [[ -d /${(L)m} ]] && export MSYSTEM=$m && break; done
fi
source "$HOME/.config/shell/msys.sh"
