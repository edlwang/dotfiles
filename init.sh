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

enable_ssh_agent_socket() {
    if [ ! -f /usr/lib/systemd/user/ssh-agent.socket ]; then
        warn "The distribution ssh-agent.socket is missing; check openssh-clients."
    elif (( EUID == 0 )); then
        warn "Run systemctl --user enable --now ssh-agent.socket as your regular user."
    elif ! systemctl --user enable --now ssh-agent.socket; then
        warn "Could not enable ssh-agent.socket; retry from your normal user session."
    fi
}

echo "Setting up dotfiles"
mkdir -p -m 700 "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
# OpenSSH requires the shared client config to be writable only by its owner.
find "$DOTFILES_PATH/ssh/config" -maxdepth 0 -perm /022 -exec chmod go-w -- {} +
for_each_dotfile_link setup_symlink
seed_sway_local_config
enable_ssh_agent_socket

ensure_tools_on_path
setup_pyenv
setup_completions

# Don't source ~/.bashrc here: this runs in its own non-interactive subshell, so
# nothing it sets could propagate to the parent shell. Reload it yourself.
echo
echo "Done. Log in again to load the session environment."
