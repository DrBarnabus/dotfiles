# pnpm
export PNPM_HOME="$HOME/.local/share/pnpm"
_prepend_path "$PNPM_HOME"
_prepend_path "$PNPM_HOME/bin"

# .NET
export DOTNET_ROOT="$HOME/.dotnet"
_append_path "$DOTNET_ROOT"
_append_path "$DOTNET_ROOT/tools"
