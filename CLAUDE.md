# CLAUDE.md

Personal dotfiles repository — syncs configuration files across machines using Git and symlinks, with support for partial file extraction.

## Key Concepts

**Extract Feature**: For config files where only part needs version control (e.g., extracting `mcpServers` from `~/.claude.json`):

- On first install: Extracts specified field FROM home TO repo
- On subsequent runs: Syncs FROM repo TO home

**Directory Symlink Modes**:

- `contents` (default): Copies directory contents to repo and symlinks the directory
- `directory`: Symlinks the entire directory as-is, storing it directly in the config folder

**Path Overrides**: For tools that use different config paths on certain platforms, use `path_overrides` in source entries:

```json
{
  "path": "~/.config/sometool",
  "type": "directory",
  "path_overrides": {
    "windows": "~/AppData/Local/sometool"
  }
}
```

Prefer setting `XDG_CONFIG_HOME=~/.config` for XDG-aware tools; use `path_overrides` only when a tool ignores XDG on a specific platform.

## Common Commands

```bash
./scripts/install.sh                # Initial setup or re-sync
./scripts/update.sh                 # Pull changes and verify configs
./scripts/update.sh --skip-pull     # Update without git pull
./scripts/update.sh --dry-run       # Preview changes without applying
./scripts/manage.sh list --verbose  # Show status with symlink verification
./scripts/manage.sh remove vim      # Remove config (archives to backups/)

# Adding configurations
./scripts/manage.sh add vim ~/.vimrc ~/.vim/
./scripts/manage.sh add claude ~/.claude.json --extract mcpServers:mcp-servers.json
./scripts/manage.sh add shell ~/.bashrc --platform linux,wsl
./scripts/manage.sh add zsh ~/.zshrc --platform '!windows'
./scripts/manage.sh add nvim ~/.config/nvim --symlink-mode directory
```

## Implementation Notes

- All scripts require `jq` — no fallback
- Scripts use `var=$((var + 1))` instead of `((var++))` due to `set -e` compatibility
- Extract sync direction varies per script: manage.sh skips extract files, install.sh checks repo file existence to pick direction, update.sh always syncs FROM repo TO home
- Sources array parsing uses `jq -c '.[]'` with process substitution to avoid subshell issues
- Platform detection supports: linux, darwin, wsl, windows (Git Bash/MSYS2)
- Platform filters support `!` negation (e.g. `["!windows"]` matches all except Windows)
- Repo file path is `files/<group>/<basename>`; use `target_overrides` (e.g. `{"darwin": "keys.macos.json"}`) for per-platform variants of the same file
- On Windows, real NTFS symlinks require Developer Mode + `MSYS=winsymlinks:nativestrict`
- Symlinks are never overwritten if pointing elsewhere (safety)
- herdr-core on Windows runs `zsh.exe -l` directly: it tracks a pane's folder through the process it started, and MSYS `exec zsh` leaves the original `bash.exe` behind with a folder that never changes. `.zshenv` supplies what Git Bash's wrapper and `.bashrc` would (`MSYSTEM`, `shell/msys.sh`)
- herdr-core on WSL needs `loginctl enable-linger` (machine-local, not tracked), or logind tears down `/run/user/<uid>` and breaks fnm/node in panes
- Never export `FPATH` from zsh: MSYS2 rewrites exported path-like vars to Windows form when the environment crosses into a native `.exe` and never converts them back, so a herdr pane's zsh imports a `;`-joined value and every `autoload` fails. `.bashrc` unsets a mangled `FPATH` and `shell/msys.sh` sets `MSYS2_ENV_CONV_EXCL`

## Vendored Skills

Some skills under `files/claude/skills/` are vendored from upstream rather than authored here (e.g. `angular-developer` from `angular/angular`, MIT). They are committed as-is and updated manually — they do not auto-update. Refresh against upstream and review the resulting diff before committing:

```bash
npx skills add https://github.com/angular/angular --skill angular-developer --global --copy -y
```

`--global --copy` writes real files into `~/.claude/skills`, which is symlinked to this repo.

## Git Configuration

Before committing, check `files/git/.gitconfig` for any `[maintenance]` sections. These are machine-specific and must be moved to `~/.gitconfig.local` rather than committed to the repository.
