# Daniel's Dotfiles

Personal dotfiles using Git and symlinks to synchronise configuration files across machines, with support for platform-specific configs and partial JSON file extraction.

## Quick Start

On a fresh machine:

1. Create an SSH key with `ssh-keygen -t ed25519`, and add the public key to [GitHub](https://github.com/settings/keys) as both an authentication key and a signing key
2. Clone the repository:
   ```bash
   git clone git@github.com:DrBarnabus/dotfiles.git ~/.dotfiles
   ```
3. Follow the steps for your [platform](#platform-support), which install the dependencies and run `./scripts/install.sh`
4. Set the signing key, as commits fail without one:
   ```bash
   git config --file ~/.gitconfig.local user.signingkey ~/.ssh/id_ed25519.pub
   ```
5. Add the public key to `files/git/.gitallowedsigners`, so its signatures verify locally

`~/.gitconfig.local` is not tracked, and overrides anything in the tracked `.gitconfig`.

Afterwards:

```bash
./scripts/install.sh    # Create symlinks and import files (safe to re-run)
./scripts/update.sh     # Pull changes, verify symlinks and re-sync extracted fields
```

## Managing Configurations

```bash
# Adding configurations
./scripts/manage.sh add vim ~/.vimrc ~/.vim/
./scripts/manage.sh add bash ~/.bashrc --platform linux,wsl
./scripts/manage.sh add zsh ~/.zshrc --platform '!windows'
./scripts/manage.sh add nvim ~/.config/nvim --symlink-mode directory
./scripts/manage.sh add claude ~/.claude.json --extract mcpServers:mcp-servers.json

# Listing and removing
./scripts/manage.sh list --verbose
./scripts/manage.sh remove vim

# Update options
./scripts/update.sh --skip-pull    # Update without git pull
./scripts/update.sh --dry-run      # Preview changes without applying
```

## Configuration Structure

All dotfiles are defined in `dotfiles.json`:

```json
{
  "$schema": "./dotfiles.schema.json",
  "groups": [
    {
      "name": "vim",
      "sources": [
        { "path": "~/.vimrc", "type": "file" },
        { "path": "~/.vim/", "type": "directory", "platforms": ["linux", "darwin"] }
      ]
    }
  ]
}
```

### Source Options

- **path**: Path to the file/directory (supports `~` expansion)
- **type**: `"file"` or `"directory"`
- **platforms** (optional): Array of platforms to include. Prefix with `!` to exclude (e.g. `["!windows"]`)
- **extract** (optional): Extract a specific field from a JSON file (`field` + `target` filename)
- **path_overrides** (optional): Platform-specific path overrides (e.g. `{"windows": "~/AppData/Local/tool"}`)
- **target_overrides** (optional): Platform-specific names within `files/<group>/` (e.g. `{"darwin": "keys.macos.json"}`), for when one path needs different content per platform
- **symlink_mode** (optional): `"contents"` (default) copies directory contents; `"directory"` symlinks the whole folder

### Repository Layout

```
~/.dotfiles/
├── dotfiles.json          # Configuration manifest
├── dotfiles.schema.json   # JSON schema for validation
├── files/                 # Managed configuration files
├── scripts/
│   ├── lib.sh             # Shared utility functions
│   ├── install.sh         # Creates symlinks and imports files
│   ├── update.sh          # Updates symlinks and syncs changes
│   └── manage.sh          # Add/remove/list configurations
└── backups/               # Automatic backups (last 5 runs kept)
```

## Platform Support

Detected automatically: `linux`, `darwin`, `wsl`, `windows` (Git Bash/MSYS2).

### Dependencies

- **git** — Version control
- **jq** — JSON parsing
- **[herdr](https://herdr.dev)** — Terminal (herdr-app, with herdr-core running the panes)
- **CaskaydiaCove Nerd Font Mono** — Font set in the herdr-app settings
- **zsh** — Shell
- **neovim** — Editor
- **bat** — File viewer (replaces cat)
- **eza** — File listing (replaces ls)
- **fzf** — Fuzzy finder
- **zoxide** — Smart directory navigation
- **git-delta** — Git diff viewer
- **oh-my-posh** — Shell prompt theme
- **fnm** — Node.js version manager
- **Node.js** — JavaScript runtime (installed via fnm)
- **rustup** — Rust toolchain (needed to install tree-sitter-cli)
- **gh** — GitHub CLI
- **make** — Build tool
- **gcc** — C compiler
- **llvm** — Compiler toolchain (needed by tree-sitter-cli)
- **ripgrep** — Fast text search (needed by Neovim Telescope)
- **fd** — Fast file finder (needed by Neovim Telescope)
- **tree-sitter-cli** — Parser generator (needed by Neovim treesitter, installed via cargo)

The following auto-install on first launch and do not need manual setup:

- [Zinit](https://github.com/zdharma-continuum/zinit) — Zsh plugin manager
- [lazy.nvim](https://github.com/folke/lazy.nvim) — Neovim plugin manager
- [Mason](https://github.com/williamboman/mason.nvim) — Neovim LSP/formatter installer

### Windows

1. Install [Git for Windows](https://gitforwindows.org) (provides Git Bash)
2. Install zsh into Git for Windows — download the [zsh MSYS2 package](https://packages.msys2.org/packages/zsh), extract with `zstd` and copy into the Git for Windows install directory
3. Enable **Developer Mode**: Settings > For Developers (grants symlink permission)
4. Install tools:
   ```bash
   winget install jqlang.jq Neovim.Neovim junegunn.fzf ajeetdsouza.zoxide sharkdp.bat eza-community.eza dandavison.delta JanDeDobbeleer.OhMyPosh Schniz.fnm Rustlang.Rustup GitHub.cli LLVM.LLVM BurntSushi.ripgrep.MSVC sharkdp.fd
   ```
5. Open a new Git Bash window so that `jq` is found, then enable native symlinks (the managed `.bashrc` handles this afterwards) and install:
   ```bash
   export MSYS=winsymlinks:nativestrict
   ~/.dotfiles/scripts/install.sh
   ```
6. Open another Git Bash window, so that it loads fnm, then:
   ```bash
   cargo install --locked tree-sitter-cli
   fnm install --lts
   npm install -g corepack
   corepack enable pnpm
   corepack prepare pnpm@latest --activate
   rustup component add rust-analyzer
   gh auth login
   ```
7. Set `XDG_CONFIG_HOME` for Windows itself, so that herdr finds its configuration when started outside a shell (from PowerShell):
   ```powershell
   [Environment]::SetEnvironmentVariable('XDG_CONFIG_HOME', "$HOME\.config", 'User')
   ```

herdr is the terminal. `files/herdr-core/config.toml` sets its shell to the `zsh.exe` inside Git for Windows, so panes open in zsh directly, without going through Git Bash. Other Git Bash windows stay in bash.

For tools that use different paths on Windows, prefer setting `XDG_CONFIG_HOME=~/.config` for XDG-aware tools. Use `path_overrides` in `dotfiles.json` for tools that ignore XDG.

### Linux / WSL

```bash
sudo apt install git jq zsh unzip build-essential
```

Install [Homebrew on Linux](https://docs.brew.sh/Homebrew-on-Linux), then:

```bash
brew install neovim fzf zoxide bat eza git-delta oh-my-posh fnm gh llvm ripgrep fd
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
mkdir -p ~/.local/share/pnpm/bin
~/.dotfiles/scripts/install.sh
chsh -s $(which zsh)
```

Log out and back in, so that zsh loads fnm, Cargo and pnpm, then:

```bash
rustup component add rust-analyzer
cargo install --locked tree-sitter-cli
fnm install --lts
npm install -g corepack
corepack enable pnpm
corepack prepare pnpm@latest --activate
pnpm add -g wsl-open    # WSL only
gh auth login
```

On WSL, enable user lingering so herdr-core survives session teardown (from Windows):

```powershell
wsl -d Ubuntu -u root loginctl enable-linger <user>
```

### macOS

```bash
xcode-select --install
```

Install [Homebrew](https://brew.sh), then:

```bash
brew install jq neovim fzf zoxide bat eza git-delta oh-my-posh fnm gh llvm ripgrep fd
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
~/.dotfiles/scripts/install.sh
```

Open a new terminal, so that zsh loads fnm and Cargo, then:

```bash
rustup component add rust-analyzer
cargo install --locked tree-sitter-cli
fnm install --lts
npm install -g corepack
corepack enable pnpm
corepack prepare pnpm@latest --activate
gh auth login
```
