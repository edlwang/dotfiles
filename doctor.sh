#!/bin/bash

# Read-only environment diagnostics for this dotfiles repository.
set -u

usage() {
    printf '%s\n' 'Usage: ./doctor.sh [--headless | --help]' \
        '  (default)   Check shared and Linux desktop configuration.' \
        '  --headless  Check shared configuration for remote Linux machines.' \
        '  --help      Show this help.'
}

case "$#:$*" in
    0:) mode=desktop; setup_args= ;;
    1:--headless) mode=headless; setup_args=' --headless' ;;
    1:--help) usage; exit 0 ;;
    *) echo "doctor.sh: invalid arguments: $*" >&2; usage >&2; exit 2 ;;
esac

if [[ $OSTYPE != linux* ]]; then
    echo "doctor.sh: these dotfiles require Linux." >&2
    exit 1
fi

DOTFILES_PATH="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$DOTFILES_PATH/shellenv"

passes=0 warnings=0 failures=0
pass() { passes=$((passes + 1)); printf 'PASS: %s\n' "$*"; }
warn() { warnings=$((warnings + 1)); printf 'WARN: %s\n' "$*"; }
fail() { failures=$((failures + 1)); printf 'FAIL: %s\n' "$*"; }

first_cmd() {
    local cmd
    for cmd in "$@"; do
        if command -v "$cmd" >/dev/null 2>&1; then printf '%s' "$cmd"; return 0; fi
    done
    return 1
}

command_version() {
    local version
    version="$("$1" --version 2>/dev/null | head -n 1)" || version=""
    printf '%s' "${version:-version unavailable}"
}

require_command() {
    local label="$1" remedy="$2" cmd
    shift 2
    if cmd="$(first_cmd "$@")"; then
        pass "$label: $(command_version "$cmd")"
    else
        fail "$label is required (tried: $*). $remedy"
    fi
}

optional_command() {
    local label="$1" purpose="$2" cmd
    shift 2
    if cmd="$(first_cmd "$@")"; then
        pass "$label (optional): $(command_version "$cmd")"
    else
        warn "$label is optional; $purpose (tried: $*)"
    fi
}

if have_cmd nvim; then
    nvim_version="$(nvim --version 2>/dev/null | head -n 1 | sed -n 's/^NVIM v\([0-9][0-9.]*\).*/\1/p')"
    nvim_major="${nvim_version%%.*}"
    nvim_minor="${nvim_version#*.}"
    nvim_minor="${nvim_minor%%.*}"
    if [[ "$nvim_major" =~ ^[0-9]+$ && "$nvim_minor" =~ ^[0-9]+$ ]] && \
       (( nvim_major > 0 || nvim_minor >= 11 )); then
        pass "Neovim $nvim_version meets the required minimum (0.11)"
    else
        fail "Neovim >= 0.11 is required (found: ${nvim_version:-unparseable}). Install a current Neovim release."
    fi
else
    fail "Neovim >= 0.11 is required. Install Neovim as described in README.md."
fi

require_command "Bash" "Install Bash from your distribution." bash
require_command "Git" "Install Git; it bootstraps and updates Neovim plugins." git
uv_label=uv
if [[ "$mode" == desktop ]]; then
    check_tool=require_command
    uv_label="uv (used by Sway window transparency)"
    require_command "WezTerm" "Install WezTerm as described in README.md." wezterm
    if clipboard="$(first_cmd wl-copy xclip xsel)"; then
        pass "Linux clipboard provider: $clipboard"
    else
        fail "A Linux clipboard provider is required. Install wl-clipboard (Wayland) or xclip/xsel (X11)."
    fi
else
    check_tool=optional_command
    if have_cmd ssh; then pass "OpenSSH client available"
    else fail "The OpenSSH client is required to use the shared SSH config."; fi
fi
"$check_tool" "Starship" "Install Starship from starship.rs." starship
"$check_tool" "$uv_label" "Install uv from astral.sh/uv, then re-run setup." uv
"$check_tool" "Node.js" "Install Node.js and ensure node or nodejs is on PATH." node nodejs
"$check_tool" "npm" "Install npm for Mason and markdown-preview." npm
"$check_tool" "ripgrep" "Install ripgrep (the executable is rg)." rg
"$check_tool" "fd" "Install fd; Debian/Ubuntu may provide it as fdfind." fd fdfind
"$check_tool" "tree-sitter CLI" "Install the tree-sitter CLI." tree-sitter
"$check_tool" "make" "Install make and your distribution's build tools." make
"$check_tool" "C compiler" "Install GCC or Clang." cc gcc clang

if [ -r /usr/share/bash-completion/bash_completion ] || [ -r /etc/bash_completion ] || \
   [ -r "${HOMEBREW_PREFIX:-/nonexistent}/etc/profile.d/bash_completion.sh" ]; then
    pass "bash-completion (optional): loader found"
else
    warn "bash-completion is optional; install it for generated command completions"
fi
optional_command "TeX" "install a TeX distribution for VimTeX/texlab" latex pdflatex xelatex lualatex
if [[ "$mode" == desktop ]]; then
    optional_command "PDF viewer" "install a viewer for VimTeX PDF preview" zathura okular evince
fi
optional_command "jai" "install it to use the configured agent sandbox" jai
optional_command "Rust toolchain" "install rustup/cargo to work on Rust projects" rustup cargo rustc
if ! have_cmd fzf; then
    warn "fzf is optional; install a build that supports fzf --bash for Bash's Ctrl-R/Ctrl-T fuzzy search"
elif fzf_bash_snippet="$(fzf --bash 2>/dev/null)" && [ -n "$fzf_bash_snippet" ]; then
    pass "fzf (optional): $(command_version fzf), Bash integration available (fzf --bash)"
else
    warn "fzf is optional; fzf's Ctrl-R/Ctrl-T bindings are unavailable. Upgrade fzf to a build that supports fzf --bash."
fi
unset fzf_bash_snippet
if [[ "$mode" == desktop ]]; then
    optional_command "Waybar" "install it to use the configured Sway status bar" waybar
    optional_command "Python 3" "install it for Waybar's custom GPU module" python3
    optional_command "wlsunset" "install it for the night light in Sway and Waybar" wlsunset
    if have_cmd swaync && have_cmd swaync-client; then
        pass "SwayNotificationCenter (optional): swaync and swaync-client found"
    else
        warn "SwayNotificationCenter is optional; install swaync and swaync-client for Sway notifications"
    fi
fi

# Mason installs Stylua into Neovim's data dir, which is usually not on PATH, so
# check the Mason bin dir as well before warning.
mason_bin="${XDG_DATA_HOME:-$HOME/.local/share}/nvim/mason/bin"
if stylua_cmd="$(first_cmd stylua "$mason_bin/stylua")"; then
    pass "Stylua (optional): $(command_version "$stylua_cmd")"
else
    warn "Stylua is optional; Mason installs it for Lua formatting on first Neovim launch"
fi

# Absolutize a path. A relative path is resolved against $2 (default: cwd); when
# $1 is a symlink target, pass the link's own directory so relative targets --
# which are relative to the link, not the caller's cwd -- resolve correctly.
normalized_path() {
    local path="$1" dir base anchor
    anchor="${2:-$PWD}"
    case "$path" in
        /*) ;;
        *)
            dir="$(dirname "$path")"; base="$(basename "$path")"
            path="$(cd "$anchor" 2>/dev/null && cd "$dir" 2>/dev/null && printf '%s/%s' "$PWD" "$base")" || : ;;
    esac
    printf '%s' "$path"
}

check_link() {
    local source="$1" destination="$2" actual expected
    expected="$(normalized_path "$source")"
    if [ ! -L "$destination" ]; then
        if [ -e "$destination" ]; then fail "$destination is not a symlink. Back it up, then re-run init.sh."
        else fail "$destination is missing. Run: bash \"$DOTFILES_PATH/init.sh\"$setup_args"; fi
        return
    fi
    actual="$(normalized_path "$(readlink "$destination")" "$(dirname "$destination")")"
    if [ "$actual" != "$expected" ]; then
        fail "$destination points to $actual, expected $expected. Re-run init.sh after resolving the existing link."
    elif [ ! -e "$destination" ]; then
        fail "$destination is a dangling symlink to $actual. Restore the repository target or re-run init.sh."
    else pass "$destination -> $expected"; fi
}

if . "$DOTFILES_PATH/dotfile_links.sh"; then
    shell_conflicts=
    if [[ "$mode" == headless ]]; then
        shell_conflicts="$(unmanaged_shell_files)"
        if [[ -n "$shell_conflicts" ]]; then
            warn "Existing shell startup files need manual review (see README.md):"$'\n'"$shell_conflicts"
        fi
    fi
    for_each_dotfile_link check_link "$mode" "$shell_conflicts"
else
    fail "Could not load $DOTFILES_PATH/dotfile_links.sh."
fi

activate="$HOME/py313/bin/activate"
if [ -f "$activate" ]; then pass "Optional Python 3.13 environment: $activate"
else warn "$activate is absent; run init.sh with uv available to create it"; fi

completion_dir="${XDG_DATA_HOME:-$HOME/.local/share}/bash-completion/completions"
for completion in uv uvx pixi rustup cargo; do
    if have_cmd "$completion"; then
        if [ -s "$completion_dir/$completion" ]; then pass "Generated completion: $completion_dir/$completion"
        else warn "$completion is installed but its generated completion is absent; re-run init.sh"; fi
    fi
done

printf '\nSummary: %d PASS, %d WARN, %d FAIL\n' "$passes" "$warnings" "$failures"
if [ "$failures" -gt 0 ]; then
    printf 'Run bash "%s/init.sh"%s to repair required links; see README.md for dependency installation.\n' "$DOTFILES_PATH" "$setup_args"
    exit 1
fi
