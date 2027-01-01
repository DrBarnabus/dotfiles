# fnm/deno/local-bin bootstrap
[ -s "$HOME/.local/bin/env" ] && . "$HOME/.local/bin/env"

# Non-interactive shells join an inherited fnm session instead of starting their
# own. Claude Code takes its PATH from such a shell but not FNM_MULTISHELL_PATH,
# and fnm needs the two to match.
if [[ $- != *i* && -d "${FNM_MULTISHELL_PATH:-}" ]]; then
  case "$_platform" in
    windows) _prepend_path "$(cygpath -u "$FNM_MULTISHELL_PATH")" ;;
    *) _prepend_path "$FNM_MULTISHELL_PATH/bin" ;;
  esac
elif command -v fnm >/dev/null 2>&1; then
  eval "$(fnm env --use-on-cd --shell "$_shell")"
fi

[ -s "$HOME/.deno/env" ] && . "$HOME/.deno/env"
