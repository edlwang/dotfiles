#!/bin/bash
set -eEuo pipefail
trap 'printf "Provisioning check failed at line %d\n" "$LINENO" >&2' ERR

work="$1/provisioning"
repo="$work/repo"
bin="$work/bin"
desktop_bin="$work/desktop-bin"
home="$work/home"
config="$work/xdg config"
data="$work/xdg data"
cluster_path="$work/site/bin"
mkdir -p "$repo/ssh" "$bin" "$desktop_bin" "$home" "$cluster_path"

# Use the real checkout from a fixture with a private copy of the one source
# file the installer may chmod.
for source in "$PWD"/*; do
    [[ ${source##*/} == ssh ]] || ln -s "$source" "$repo/"
done
cp ssh/config "$repo/ssh/config"
chmod 666 "$repo/ssh/config"

for cmd in bash chmod cp dirname find git head ln mkdir mktemp mv readlink rm sed; do
    ln -s "$(command -v "$cmd")" "$bin/$cmd"
done
cat > "$bin/nvim" <<'EOF'
#!/bin/bash
echo 'NVIM v0.11.0'
EOF
# The doctor only checks whether an SSH client is present. The real parser
# check runs separately when OpenSSH is available.
ln -s "$bin/bash" "$bin/ssh"
cat > "$bin/date" <<'EOF'
#!/bin/bash
echo 20000101_000000
EOF
cat > "$bin/systemctl" <<'EOF'
#!/bin/bash
printf '%s\n' "$*" >> "$HOME/systemctl.log"
if [[ -e "$HOME/fail-systemctl" ]]; then
    exit 1
fi
EOF
cat > "$desktop_bin/uv" <<'EOF'
#!/bin/bash
case "$*" in
    "venv $HOME/py313 --seed --python 3.13")
        printf '%s\n' "venv (UV_OFFLINE=${UV_OFFLINE:-})" >> "$HOME/uv.log"
        if [[ -e "$HOME/fail-uv" ]]; then exit 1; fi
        mkdir -p "$HOME/py313/bin"
        printf '%s\n' '# fixture' > "$HOME/py313/bin/activate"
        ;;
    "run --no-project --with i3ipc $XDG_CONFIG_HOME/sway/inactive-windows-transparency.py --help")
        [[ $# == 6 && -f "$5" && ! -e "$HOME/fail-uv" ]] || exit 1
        printf '%s\n' "transparency (UV_OFFLINE=${UV_OFFLINE:-})" >> "$HOME/transparency.log"
        ;;
    'generate-shell-completion bash')
        if [[ -e "$HOME/fail-uv" ]]; then exit 1; fi
        printf '%s\n' '# uv completion'
        ;;
    *) exit 1 ;;
esac
EOF
chmod +x "$bin/date" "$bin/nvim" "$bin/systemctl" "$desktop_bin/uv"

isolated() {
    env -i HOME="$home" XDG_CONFIG_HOME="$config" XDG_DATA_HOME="$data" \
        XDG_RUNTIME_DIR="$work/runtime" PATH="$cluster_path:$bin" "$@"
}

assert_link() {
    [[ -e "$2" && $(readlink "$2") == "$repo/$1" ]]
}

assert_shared() {
    assert_link ssh/config "$home/.ssh/config"
    assert_link gitconfig "$home/.gitconfig"
    assert_link nvim "$config/nvim"
    assert_link jai/jairc "$home/.jai/.jairc"
    assert_link codex/prompts "$home/.codex/prompts"
    assert_link claude/settings.json "$home/.claude/settings.json"
    assert_link gemini/antigravity-cli/skills "$home/.gemini/antigravity-cli/skills"
}

output=$(isolated "$repo/init.sh" --help)
[[ $output == *'Usage:'* && $output == *--headless* && $output == *--help* && $output == *default* ]]
for invalid in --bad '--headless --help' ''; do
    if isolated "$repo/init.sh" "$invalid" > "$work/invalid.log" 2>&1; then
        echo "Installer accepted unexpected argument '$invalid'" >&2
        exit 1
    fi
    grep -q 'invalid arguments' "$work/invalid.log"
done
if isolated "$repo/init.sh" --headless --help > "$work/invalid.log" 2>&1; then
    echo "Installer accepted two arguments" >&2
    exit 1
fi
[[ ! -e "$home/.ssh" && ! -e "$config" && ! -e "$data" ]]

# Headless setup with no site-written dotfiles, no graphical session, no user
# bus, a site PATH, and none of the optional tools.
output=$(isolated "$repo/init.sh" --headless 2>&1)
[[ $output == *'uv not found; skipping venv'* && $output != *ssh-agent.socket* ]]
assert_shared
for startup in profile bash_profile bashrc shellenv bash_aliases; do
    assert_link "$startup" "$home/.$startup"
done
for app in environment.d wezterm sway swaylock fuzzel fcitx5 nmtui swaync waybar; do
    [[ ! -e "$config/$app" && ! -L "$config/$app" ]]
done
[[ ! -e "$home/systemctl.log" && ! -e "$home/py313" ]]
[[ $(stat -c '%a' "$home/.ssh") == 700 && $(stat -c '%a' "$repo/ssh/config") == 644 ]]
isolated "$repo/init.sh" --headless > "$work/headless-repeat.log" 2>&1
[[ ! -e "$home/systemctl.log" ]]
! grep -Eq 'Backing up|Creating symlink' "$work/headless-repeat.log" || exit 1
output=$(isolated "$repo/doctor.sh" --headless)
[[ $output == *'Neovim 0.11.0'* && $output == *'0 FAIL'* && $output != *WezTerm* ]]

# Simulate the generic Bash startup sequence after site-wide login setup.
mkdir -p "$home/.local/bin" "$home/.pixi/bin" "$work/runtime"
output=$(isolated PATH="$cluster_path" SLURM_JOB_ID=123 MODULEPATH=/site/modulefiles /bin/bash --noprofile --norc -ec '
    function [ {
        if [[ $1 == -r && $2 == /etc/bashrc ]]; then return 1; fi
        builtin [ "$@"
    }
    module() { printf "%s" "$MODULEPATH"; }
    original_path="$PATH"
    export PATH="$HOME/.local/bin:$HOME/.local/bin:$PATH:$HOME/.pixi/bin"
    . "$HOME/.bash_profile"
    . "$HOME/.bash_profile"
    [[ $PATH == "$HOME/.local/bin:$HOME/.pixi/bin:$original_path" ]]
    [[ $SLURM_JOB_ID == 123 && $(module) == /site/modulefiles ]]
    [[ -z ${SSH_AUTH_SOCK+x} ]]
    printf "%s\n" non-interactive-ok
' 2>&1)
[[ $output == non-interactive-ok ]]
isolated PATH="$cluster_path" /bin/bash --noprofile --norc -ic '
    function [ {
        if [[ $1 == -r && $2 == /etc/bashrc ]]; then return 1; fi
        builtin [ "$@"
    }
    . "$HOME/.bashrc"
    [[ $PS1 == "\u@\h:\w\\$ " ]] && type pyenv >/dev/null
' > "$work/interactive.log" 2>&1

# An existing .bash_login stays the Bash login entry point. Preserve the full
# chain, including indirect startup files, and leave private config alone.
home="$work/cluster-home"
config="$home/.config"
data="$home/.local/share"
mkdir -p "$home/.ssh" "$home/.codex"
printf '%s\n' 'export SITE_PROFILE=kept' > "$home/.bash_login"
printf '%s\n' 'export SITE_RC=kept' > "$home/.bashrc"
printf '%s\n' '# private SSH config' > "$home/.ssh/config.local"
printf '%s\n' '# private Codex config' > "$home/.codex/config.toml"
output=$(isolated "$repo/init.sh" --headless 2>&1)
[[ $output == *'Keeping the existing shell startup files'* && $output == *'.bash_login'* ]]
[[ -f "$home/.bash_login" && ! -L "$home/.bash_login" && ! -e "$home/.bash_profile" ]]
[[ $(< "$home/.bashrc") == 'export SITE_RC=kept' && ! -L "$home/.bashrc" ]]
[[ $(< "$home/.ssh/config.local") == '# private SSH config' ]]
[[ $(< "$home/.codex/config.toml") == '# private Codex config' ]]
[[ ! -e "$home/systemctl.log" ]]
assert_shared
output=$(isolated "$repo/doctor.sh" --headless)
[[ $output == *'Existing shell startup files need manual review'* && $output == *'0 FAIL'* ]]

# uv is also available in headless mode. A failed offline venv attempt still
# reaches completion setup and leaves the shared links and private files intact.
touch "$home/fail-uv"
output=$(isolated PATH="$bin:$desktop_bin" UV_OFFLINE=1 "$repo/init.sh" --headless 2>&1)
[[ $output == *"'uv venv' failed"* && $output == *'Generating bash completions'* ]]
[[ $(< "$home/uv.log") == 'venv (UV_OFFLINE=1)' ]]
[[ ! -e "$home/py313" && ! -e "$home/systemctl.log" && ! -e "$home/transparency.log" ]]
assert_shared

# Desktop from an SSH connection still provisions all desktop features.
home="$work/desktop-home"
config="$work/desktop config"
data="$work/desktop data"
completion="$data/bash-completion/completions/uv"
mkdir -p "$home/.ssh" "$config/waybar" "$config/sway"
printf '%s\n' 'old rc' > "$home/.bashrc"
printf '%s\n' 'old SSH config' > "$home/.ssh/config"
ln -s missing "$config/waybar/config"
ln -s private-machine-config "$config/sway/config.local"
desktop() {
    isolated PATH="$bin:$desktop_bin" SSH_CONNECTION='fixture' UV_OFFLINE=1 "$repo/init.sh"
}
desktop > "$work/desktop.log" 2>&1
assert_shared
assert_link profile "$home/.profile"
assert_link wezterm "$config/wezterm"
assert_link environment.d/ssh-agent.conf "$config/environment.d/ssh-agent.conf"
assert_link sway/config "$config/sway/config"
assert_link sway/inactive-windows-transparency.py "$config/sway/inactive-windows-transparency.py"
[[ $(< "$home/transparency.log") == 'transparency (UV_OFFLINE=1)' ]]
output=$(isolated PATH="$bin:$desktop_bin" "$repo/doctor.sh") || :
[[ $output == *"PASS: $config/sway/inactive-windows-transparency.py -> $repo/sway/inactive-windows-transparency.py"* ]]
[[ $(< "$home/transparency.log") == 'transparency (UV_OFFLINE=1)' ]]
assert_link sway/window-switcher.sh "$config/sway/window-switcher.sh"
assert_link swaylock/config "$config/swaylock/config"
assert_link waybar/config.jsonc "$config/waybar/config"
assert_link fuzzel/fuzzel.ini "$config/fuzzel/fuzzel.ini"
assert_link swaync/config.json "$config/swaync/config.json"
assert_link fcitx5/conf/waylandim.conf "$config/fcitx5/conf/waylandim.conf"
assert_link nmtui/palette "$config/nmtui/palette"
[[ $(readlink "$config/sway/config.local") == private-machine-config ]]
[[ -f "$home/py313/bin/activate" && $(< "$completion") == '# uv completion' ]]
[[ $(< "$home/uv.log") == 'venv (UV_OFFLINE=1)' ]]
backups=("$home"/dotfiles_backup_*)
[[ ${#backups[@]} == 1 && $(< "${backups[0]}/.bashrc") == 'old rc' ]]
[[ $(< "${backups[0]}/ssh/config") == 'old SSH config' ]]
[[ $(readlink "${backups[0]}/waybar/config") == missing ]]
if [[ -f /usr/lib/systemd/user/ssh-agent.socket && $EUID != 0 ]]; then
    [[ $(< "$home/systemctl.log") == '--user enable --now ssh-agent.socket' ]]
fi
desktop > "$work/desktop-repeat.log" 2>&1
! grep -Eq 'Backing up|Creating symlink' "$work/desktop-repeat.log" || exit 1
[[ $(< "$home/uv.log") == 'venv (UV_OFFLINE=1)' ]]

# Two conflicts during the same wall-clock second retain both backups.
rm "$home/.bashrc" "$config/sway/config.local"
printf '%s\n' 'second rc' > "$home/.bashrc"
touch "$home/fail-uv" "$home/fail-systemctl"
desktop > "$work/desktop-conflict.log" 2>&1
assert_link bashrc "$home/.bashrc"
cmp "$repo/sway/config.local.example" "$config/sway/config.local"
[[ $(< "$completion") == '# uv completion' ]]
grep -q 'could not generate uv completion' "$work/desktop-conflict.log"
grep -q 'Could not prepare Sway window transparency' "$work/desktop-conflict.log"
if [[ -f /usr/lib/systemd/user/ssh-agent.socket && $EUID != 0 ]]; then
    grep -q 'Could not enable ssh-agent.socket' "$work/desktop-conflict.log"
fi
backups=("$home"/dotfiles_backup_*)
[[ ${#backups[@]} == 2 ]]
grep -Fxq 'old rc' "${backups[@]/%//.bashrc}"
grep -Fxq 'second rc' "${backups[@]/%//.bashrc}"

before=$(find "$config" -type l -printf '%p -> %l\n' | sort)
agent_calls=$(cat "$home/systemctl.log" 2>/dev/null || :)
isolated "$repo/init.sh" --headless > "$work/switch.log" 2>&1
[[ $before == "$(find "$config" -type l -printf '%p -> %l\n' | sort)" ]]
cmp "$repo/sway/config.local.example" "$config/sway/config.local"
[[ $agent_calls == "$(cat "$home/systemctl.log" 2>/dev/null || :)" ]]
