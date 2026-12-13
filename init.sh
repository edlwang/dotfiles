#!/bin/bash
set -euo pipefail

usage() {
    printf '%s\n' 'Usage: ./init.sh [--headless | --help]' \
        '  (default)   Install shared and Linux desktop configuration.' \
        '  --headless  Install shared configuration for remote Linux machines.' \
        '  --help      Show this help.'
}

case "$#:$*" in
    0:) mode=desktop ;;
    1:--headless) mode=headless ;;
    1:--help) usage; exit 0 ;;
    *) echo "init.sh: invalid arguments: $*" >&2; usage >&2; exit 2 ;;
esac

if [[ $OSTYPE != linux* ]]; then
    echo "init.sh: these dotfiles require Linux." >&2
    exit 1
fi

DOTFILES_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

. "$DOTFILES_PATH/shellenv"
. "$DOTFILES_PATH/dotfile_links.sh"

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
BACKUP_DIR=

# Back up any existing file, then symlink ours in its place.
setup_symlink() {
    local src_file="$1"
    local dest_file="$2"
    local backup_subdir="$3"
    local backup_dir

    if [ ! -e "$src_file" ]; then
        echo "Error: $src_file does not exist"
        return 1
    fi

    if [ -e "$dest_file" ] || [ -L "$dest_file" ]; then
        if [ -L "$dest_file" ] && [ "$(readlink "$dest_file")" = "$src_file" ]; then
            echo "Symlink already correct for $dest_file"
            return 0
        fi

        if [ -z "$BACKUP_DIR" ]; then
            BACKUP_DIR="$(mktemp -d "$HOME/dotfiles_backup_$(date +%Y%m%d_%H%M%S)_XXXXXX")"
        fi
        backup_dir="$BACKUP_DIR${backup_subdir:+/$backup_subdir}"
        echo "Backing up existing $dest_file to $backup_dir"
        mkdir -p "$backup_dir"
        mv -T -- "$dest_file" "$backup_dir/${dest_file##*/}"
    fi

    mkdir -p "$(dirname "$dest_file")"
    echo "Creating symlink $dest_file -> $src_file"
    ln -sT -- "$src_file" "$dest_file"
}

# Warn to stderr with a uniform prefix.
warn() {
    echo "Warning: $*" >&2
}

# Surface common user-level tool dirs so the opportunistic steps below find a tool
# you installed there but that isn't on this non-interactive shell's PATH (the
# uv/starship installers use ~/.local/bin; rustup/cargo use ~/.cargo/bin).
# path_prepend no-ops on missing dirs. The tools themselves are user-installed.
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
        echo "uv not found; skipping venv. Re-run setup with uv available to create it."
        return
    fi

    echo "Setting up pyenv"
    # uv may download Python and seed packages. Honor its environment settings
    # (including UV_OFFLINE) and continue to completions if it fails.
    if uv venv "$HOME/py313" --seed --python 3.13; then
        echo "Pyenv setup"
        echo "run pyenv to activate"
    else
        warn "'uv venv' failed; skipping. Re-run setup to retry."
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
    # (the generator can differ -- cargo's comes from rustup). Write then rename
    # so a failed generation leaves no empty file shadowing the real completion.
    gen_completion() {
        local cmd="$1"; shift
        local temp
        have_cmd "$cmd" && have_cmd "$1" || return 0
        temp="$(mktemp "$dir/$cmd.XXXXXX")"
        if "$@" > "$temp" 2>/dev/null; then
            mv -fT -- "$temp" "$dir/$cmd"
        else
            rm -f -- "$temp"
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

prepare_sway_transparency() {
    if ! have_cmd uv; then
        warn "uv is unavailable; install it for Sway window transparency, then re-run setup."
        return
    fi

    echo "Preparing Sway window transparency"
    # The helper imports i3ipc before handling --help, which exits before opening Sway IPC.
    if ! uv run --no-project --with i3ipc "$config_dir/sway/inactive-windows-transparency.py" --help >/dev/null; then
        warn "Could not prepare Sway window transparency; re-run setup to retry."
    fi
}

enable_ssh_agent_socket() {
    if [ ! -f /usr/lib/systemd/user/ssh-agent.socket ]; then
        warn "The distribution ssh-agent.socket is missing; check openssh-clients."
    elif (( EUID == 0 )); then
        warn "Run systemctl --user enable --now ssh-agent.socket as your regular user."
    elif ! have_cmd systemctl; then
        warn "systemctl is unavailable; skipping ssh-agent.socket setup."
    elif ! systemctl --user enable --now ssh-agent.socket; then
        warn "Could not enable ssh-agent.socket; retry from your normal user session."
    fi
}

echo "Setting up dotfiles ($mode)"
shell_conflicts=
if [[ "$mode" == headless ]]; then
    shell_conflicts="$(unmanaged_shell_files)"
    if [[ -n "$shell_conflicts" ]]; then
        warn "Keeping the existing shell startup files. Review these paths before integrating the dotfiles (see README.md):"$'\n'"$shell_conflicts"
    fi
fi

mkdir -p -m 700 "$HOME/.ssh"
chmod 700 "$HOME/.ssh"
# OpenSSH requires the shared client config to be writable only by its owner.
find "$DOTFILES_PATH/ssh/config" -maxdepth 0 -perm /022 -exec chmod go-w -- {} +
for_each_dotfile_link setup_symlink "$mode" "$shell_conflicts"
ensure_tools_on_path
if [[ "$mode" == desktop ]]; then
    seed_sway_local_config
    enable_ssh_agent_socket
    prepare_sway_transparency
fi

setup_pyenv
setup_completions

# Don't source ~/.bashrc here: this runs in its own non-interactive subshell, so
# nothing it sets could propagate to the parent shell. Reload it yourself.
echo
echo "Done. Log in again to load the session environment."
