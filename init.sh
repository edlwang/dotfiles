#!/bin/bash
set -euo pipefail

if [[ $OSTYPE != linux* ]]; then
    echo "init.sh: these dotfiles require Linux." >&2
    exit 1
fi

DOTFILES_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

. "$DOTFILES_PATH/shellenv"
. "$DOTFILES_PATH/dotfile_links.sh"

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
BACKUP_DIR="$HOME/dotfiles_backup_$(date +%Y%m%d_%H%M%S)"

# Back up any existing file, then symlink ours in its place.
setup_symlink() {
    local src_file="$1"
    local dest_file="$2"
    local backup_subdir="$3"
    local backup_dir="$BACKUP_DIR${backup_subdir:+/$backup_subdir}"

    if [ ! -e "$src_file" ]; then
        echo "Error: $src_file does not exist"
        return 1
    fi

    if [ -e "$dest_file" ] || [ -L "$dest_file" ]; then
        if [ -L "$dest_file" ] && [ "$(readlink "$dest_file")" = "$src_file" ]; then
            echo "Symlink already correct for $dest_file"
            return 0
        fi

        echo "Backing up existing $dest_file to $backup_dir"
        mkdir -p "$backup_dir"
        mv "$dest_file" "$backup_dir/"
    fi

    mkdir -p "$(dirname "$dest_file")"
    echo "Creating symlink $dest_file -> $src_file"
    ln -s "$src_file" "$dest_file"
}

# Rename a user-owned override only when its new path is free.
migrate_local_file() {
    local old_file="$1" new_file="$2"

    if { [ -f "$old_file" ] || [ -L "$old_file" ]; } &&
       [ ! -e "$new_file" ] && [ ! -L "$new_file" ]; then
        echo "Moving $old_file to $new_file"
        mv -n -- "$old_file" "$new_file"
    fi
}

# Older installs linked the tracked codex/config.toml directly over Codex's
# writable user config. After the tracked defaults moved to a named profile,
# remove only that legacy link (including a dangling one after a git update) so
# Codex can create a regular local config.toml for trust and other runtime state.
migrate_codex_base_config() {
    local config="$HOME/.codex/config.toml"
    local legacy="$DOTFILES_PATH/codex/config.toml"

    if [ -L "$config" ] && \
       [ "$(readlink "$config")" = "$legacy" ]; then
        echo "Removing legacy Codex config symlink $config"
        rm -f "$config"
    fi
}

# Detach the old profile link, preserving any settings still at its target.
migrate_codex_profile() {
    local profile="$HOME/.codex/dotfiles.config.toml"
    local legacy="$DOTFILES_PATH/codex/dotfiles.config.toml"
    local temp

    if [ -L "$profile" ] && \
       [ "$(readlink "$profile")" = "$legacy" ]; then
        if [ -f "$profile" ]; then
            echo "Keeping Codex profile settings in $profile"
            temp="$(mktemp "$profile.XXXXXX")"
            if ! cat "$profile" > "$temp" || ! mv -f "$temp" "$profile"; then
                rm -f "$temp"
                return 1
            fi
        else
            echo "Removing dangling Codex profile symlink $profile"
            rm -f "$profile"
        fi
    fi
}

# Warn to stderr with a uniform prefix.
warn() {
    echo "Warning: $*" >&2
}

# Surface common user-level tool dirs so the opportunistic steps below find a tool
# you installed there but that isn't on this non-interactive shell's PATH (the
# uv/starship installers use ~/.local/bin; rustup/cargo use ~/.cargo/bin).
# path_prepend no-ops on missing dirs. init.sh installs nothing -- it's config-only.
ensure_tools_on_path() {
    path_prepend "$HOME/.local/bin"
    path_prepend "${XDG_BIN_HOME:-$HOME/.local/bin}"
    path_prepend "${CARGO_HOME:-$HOME/.cargo}/bin"
}

setup_pyenv() {
    local activate="$HOME/py313/bin/activate"

    if [ -e "$activate" ]; then
        echo "Virtual env already set up"
        echo "run pyenv to activate"
        return
    fi

    # uv is user-installed (config-only). If it's missing, skip the venv rather
    # than abort under set -e (symlinks are already done), like setup_completions.
    if ! have_cmd uv; then
        echo "uv not found; skipping venv." \
             "Install uv (or re-run init.sh in a new shell) to create it."
        return
    fi

    echo "Setting up pyenv"
    # Best-effort: `uv venv` fetches a CPython build, so a network failure warns
    # rather than aborts (setup_completions still runs after).
    if uv venv "$HOME/py313" --seed --python 3.13; then
        echo "Pyenv setup"
        echo "run pyenv to activate"
    else
        warn "'uv venv' failed; skipping. Re-run init.sh to retry."
    fi
}

# Generate bash completions into the user completions dir, where bash-completion
# lazy-loads each on first TAB (no shell-startup cost). Gate each on its command
# existing, so an absent tool produces no file. Re-run to refresh after upgrades.
setup_completions() {
    echo "Generating bash completions"
    local dir="${XDG_DATA_HOME:-$HOME/.local/share}/bash-completion/completions"
    mkdir -p "$dir"

    # gen_completion <cmd> <generator...>: file named after the looked-up command
    # (the generator can differ -- cargo's comes from rustup). Write .tmp then mv
    # so a failed generation leaves no empty file shadowing the real completion.
    gen_completion() {
        local cmd="$1"; shift
        have_cmd "$cmd" || return 0
        if "$@" > "$dir/$cmd.tmp" 2>/dev/null; then
            mv "$dir/$cmd.tmp" "$dir/$cmd"
        else
            rm -f "$dir/$cmd.tmp"
            warn "could not generate $cmd completion"
        fi
    }

    gen_completion uv     uv  generate-shell-completion bash
    gen_completion uvx    uvx --generate-shell-completion bash
    gen_completion pixi   pixi completion --shell bash
    gen_completion rustup rustup completions bash
    gen_completion cargo  rustup completions bash cargo

    echo "Completions written to $dir"
}

seed_sway_local_config() {
    local local_conf="$config_dir/sway/config.local"

    if [ ! -e "$local_conf" ] && [ ! -L "$local_conf" ]; then
        echo "Copying Sway local config template to $local_conf"
        cp -nT -- "$DOTFILES_PATH/sway/config.local.example" "$local_conf"
    fi
}

migrate_local_file "$HOME/.bashrc_local" "$HOME/.bashrc.local"
migrate_local_file "$config_dir/sway/local.conf" "$config_dir/sway/config.local"
migrate_codex_base_config
migrate_codex_profile

echo "Setting up dotfiles"
mkdir -p -m 700 "$HOME/.ssh"
for_each_dotfile_link setup_symlink
seed_sway_local_config

ensure_tools_on_path
setup_pyenv
setup_completions

# Don't source ~/.bashrc here: this runs in its own non-interactive subshell, so
# nothing it sets could propagate to the parent shell. Reload it yourself.
echo
echo "Done. Open a new shell or run:  source ~/.bashrc"
