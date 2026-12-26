#!/bin/bash
# Shared utility library for dotfiles management scripts
# Source this file near the top of install.sh, update.sh, and manage.sh

# ── Color constants ──────────────────────────────────────────────────────────

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
CYAN='\033[0;36m'
NC='\033[0m'

# ── Logging ──────────────────────────────────────────────────────────────────

log_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

log_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

log_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

log_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

# ── Platform detection ───────────────────────────────────────────────────────

detect_platform() {
    if [[ "$OSTYPE" == "linux-gnu"* ]]; then
        if grep -qi microsoft /proc/version 2>/dev/null; then
            echo "wsl"
        else
            echo "linux"
        fi
    elif [[ "$OSTYPE" == "darwin"* ]]; then
        echo "darwin"
    elif [[ "$OSTYPE" == "msys"* || "$OSTYPE" == "cygwin"* ]]; then
        echo "windows"
    else
        echo "unknown"
    fi
}

# Check whether the current platform matches a platforms filter from dotfiles.json.
#
# Supports two modes:
#   Inclusion:  ["linux", "wsl"]     → match only those platforms
#   Exclusion:  ["!windows"]         → match all platforms except windows
#
# An empty or null filter matches every platform.
check_platform_match() {
    local platforms="$1"
    local current_platform
    current_platform=$(detect_platform)

    if [[ -z "$platforms" ]] || [[ "$platforms" == "null" ]]; then
        return 0
    fi

    # Check if any entry starts with !
    if echo "$platforms" | grep -q '"!'; then
        # Negation mode: match if current platform is NOT in the negated set
        local negated
        negated=$(echo "$platforms" | jq -r '.[] | select(startswith("!")) | ltrimstr("!")')
        echo "$negated" | grep -qx "$current_platform" && return 1
        return 0
    fi

    # Inclusion mode: match if current platform IS in the list
    echo "$platforms" | grep -q "\"$current_platform\"" && return 0
    return 1
}

# ── Path utilities ───────────────────────────────────────────────────────────

expand_path() {
    local path="$1"
    path="${path/#\~/$HOME}"
    echo "${path%/}"
}

# Inverse of expand_path, for storing paths that work on any machine.
collapse_path() {
    local path
    path=$(expand_path "$1")
    if [[ "$path" == "$HOME"/* ]]; then
        path="~${path#"$HOME"}"
    fi
    echo "$path"
}

# Return the effective path for a source entry, respecting path_overrides.
# Usage: resolve_path <source_json>
resolve_path() {
    local source_json="$1"
    local current_platform
    current_platform=$(detect_platform)

    local override
    override=$(echo "$source_json" | jq -r ".path_overrides.$current_platform // empty")

    if [[ -n "$override" ]]; then
        echo "$override"
    else
        echo "$source_json" | jq -r '.path'
    fi
}

# Return the filename a source is stored under in files/<group>/, respecting
# target_overrides.
# Usage: resolve_target <source_json>
resolve_target() {
    local source_json="$1"
    local current_platform
    current_platform=$(detect_platform)

    local override
    override=$(echo "$source_json" | jq -r ".target_overrides.$current_platform // empty")

    if [[ -n "$override" ]]; then
        echo "$override"
    else
        basename "$(resolve_path "$source_json")"
    fi
}

# Return the repository path a source's symlink should point to.
# Usage: resolve_link_target <config_name> <source_json>
resolve_link_target() {
    local config_name="$1"
    local source_json="$2"

    if [[ "$(echo "$source_json" | jq -r '.symlink_mode')" == "directory" ]]; then
        echo "$REPO_DIR/files/$config_name"
    else
        echo "$REPO_DIR/files/$config_name/$(resolve_target "$source_json")"
    fi
}

# ── Dependency checking ──────────────────────────────────────────────────────

check_dependencies() {
    if ! command -v jq >/dev/null 2>&1; then
        log_error "jq is required but not installed. Please install jq first."
        log_info "On Ubuntu/Debian: sudo apt-get install jq"
        log_info "On macOS: brew install jq"
        if [[ "$(detect_platform)" == "windows" ]]; then
            log_info "On Windows: winget install jqlang.jq  OR  choco install jq  OR  scoop install jq"
        fi
        exit 1
    fi
}

# ── Backups ──────────────────────────────────────────────────────────────────

# Shared by every backup in a run, so pruning keeps or drops a run as a whole.
BACKUP_TIMESTAMP=$(date +"%Y-%m-%d_%H%M%S")
BACKUPS_TO_KEEP=5

create_backup() {
    local source="$1"
    local config_name="$2"
    local backup_path="$BACKUP_DIR/$BACKUP_TIMESTAMP/$config_name"

    if [[ -e "$source" ]]; then
        mkdir -p "$backup_path"
        log_info "Creating backup of $source"
        cp -rL "$source" "$backup_path/" || {
            log_error "Failed to backup $source"
            return 1
        }
    fi
    return 0
}

# List the timestamped backups beyond the retention limit. removed_* archives are
# not listed, as they are kept until deleted by hand.
list_excess_backups() {
    [[ -d "$BACKUP_DIR" ]] || return 0

    find "$BACKUP_DIR" -mindepth 1 -maxdepth 1 -type d -name '[0-9]*' | sort -r | tail -n "+$((BACKUPS_TO_KEEP + 1))"
}

cleanup_old_backups() {
    local backup
    while IFS= read -r backup; do
        log_info "Removing old backup (keeping last $BACKUPS_TO_KEEP): $backup"
        rm -rf "$backup"
    done < <(list_excess_backups)
}

# ── JSON helpers ─────────────────────────────────────────────────────────────

parse_json() {
    local json_file="$1"
    local query="$2"
    if [[ "$json_file" == "/dev/stdin" || "$json_file" == "-" ]]; then
        jq -r "$query"
    else
        jq -r "$query" "$json_file"
    fi
}

# ── Symlink support check (Windows) ─────────────────────────────────────────

# On Git Bash, ln -s deep-copies by default instead of creating real symlinks.
# Two things are needed for real NTFS symlinks:
#   1. Developer Mode enabled — grants SeCreateSymbolicLinkPrivilege without
#      UAC elevation (Settings > For Developers)
#   2. MSYS=winsymlinks:nativestrict — tells the MSYS layer to create native
#      symlinks instead of deep-copies
# This function verifies that real symlinks are working by creating a temp one.
check_symlink_support() {
    local test_dir
    test_dir=$(mktemp -d)
    local test_target="$test_dir/symlink_test_target"
    local test_link="$test_dir/symlink_test_link"

    echo "test" > "$test_target"
    ln -s "$test_target" "$test_link" 2>/dev/null

    local result=1
    if [[ -L "$test_link" ]]; then
        local resolved
        resolved=$(readlink "$test_link")
        if [[ "$resolved" == "$test_target" ]]; then
            result=0
        fi
    fi

    rm -rf "$test_dir"
    return $result
}
