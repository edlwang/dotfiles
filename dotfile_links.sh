# Shared by setup and doctor. Preserve the entire shell startup chain on a
# headless machine if any part may contain machine-specific initialization.
unmanaged_shell_files() {
    local file destination
    for file in shellenv profile bashrc bash_profile bash_aliases; do
        destination="$HOME/.$file"
        if [[ ( -e "$destination" || -L "$destination" ) &&
              ! ( -L "$destination" && "$(readlink "$destination")" == "$DOTFILES_PATH/$file" ) ]]; then
            printf '  %s\n' "$destination"
        fi
    done
    # Bash reads .bash_login only when .bash_profile is unavailable.
    if [[ ! -r "$HOME/.bash_profile" && ( -e "$HOME/.bash_login" || -L "$HOME/.bash_login" ) ]]; then
        printf '  %s\n' "$HOME/.bash_login"
    fi
}

# The callback receives the repository
# source, installed destination, and optional backup subdirectory.
for_each_dotfile_link() {
    local callback="$1" mode="$2" shell_conflicts="$3"
    local config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
    local source destination backup_subdir group

    # Fields are repo path, destination, backup subdirectory and install group.
    # ~/ is relative to HOME; other destinations are relative to the XDG config
    # directory. An empty third field uses the backup root.
    # Waybar prefers config to config.jsonc.
    while IFS='|' read -r source destination backup_subdir group <&3; do
        case "$group" in
            desktop) [[ "$mode" == desktop ]] || continue ;;
            shell) [[ -z "$shell_conflicts" ]] || continue ;;
        esac
        case "$destination" in
            '~/'*) destination="$HOME/${destination#\~/}" ;;
            *) destination="$config_dir/$destination" ;;
        esac
        "$callback" "$DOTFILES_PATH/$source" "$destination" "$backup_subdir"
    done 3<<'LINKS'
shellenv|~/.shellenv||shell
profile|~/.profile||shell
environment.d/ssh-agent.conf|environment.d/ssh-agent.conf|environment.d|desktop
bashrc|~/.bashrc||shell
bash_profile|~/.bash_profile||shell
nvim|nvim|
wezterm|wezterm||desktop
bash_aliases|~/.bash_aliases||shell
gitconfig|~/.gitconfig|
ssh/config|~/.ssh/config|ssh
jai/agents.common|~/.jai/agents.common|
jai/agy.conf|~/.jai/agy.conf|
jai/agy.jail|~/.jai/agy.jail|
jai/claude.conf|~/.jai/claude.conf|
jai/claude.jail|~/.jai/claude.jail|
jai/codex.conf|~/.jai/codex.conf|
jai/codex.jail|~/.jai/codex.jail|
jai/default.conf|~/.jai/default.conf|
jai/default.jail|~/.jai/default.jail|
jai/jairc|~/.jai/.jairc|
claude/commands|~/.claude/commands|
claude/settings.json|~/.claude/settings.json|claude
claude/statusline.sh|~/.claude/statusline.sh|
shared/agent-instructions.md|~/.claude/CLAUDE.md|
codex/prompts|~/.codex/prompts|
codex/rules|~/.codex/rules|
shared/agent-instructions.md|~/.codex/AGENTS.md|codex
gemini/antigravity-cli/settings.json|~/.gemini/antigravity-cli/settings.json|gemini/antigravity-cli
gemini/antigravity-cli/skills|~/.gemini/antigravity-cli/skills|
shared/agent-instructions.md|~/.gemini/antigravity-cli/AGENTS.md|gemini/antigravity-cli
shared/agent-instructions.md|~/.gemini/GEMINI.md|
sway/config|sway/config||desktop
sway/file-finder.sh|sway/file-finder.sh|sway|desktop
sway/inactive-windows-transparency.py|sway/inactive-windows-transparency.py|sway|desktop
sway/keybindings.sh|sway/keybindings.sh|sway|desktop
sway/power-menu.sh|sway/power-menu.sh|sway|desktop
sway/tree-viewer.sh|sway/tree-viewer.sh|sway|desktop
sway/utilities-menu.sh|sway/utilities-menu.sh|sway|desktop
sway/window-switcher.sh|sway/window-switcher.sh|sway|desktop
swaylock/config|swaylock/config|swaylock|desktop
fuzzel/fuzzel.ini|fuzzel/fuzzel.ini||desktop
fcitx5/conf/waylandim.conf|fcitx5/conf/waylandim.conf|fcitx5/conf|desktop
nmtui/palette|nmtui/palette|nmtui|desktop
swaync/config.json|swaync/config.json|swaync|desktop
swaync/style.css|swaync/style.css|swaync|desktop
waybar/config.jsonc|waybar/config|waybar|desktop
waybar/style.css|waybar/style.css|waybar|desktop
waybar/gpu.py|waybar/gpu.py|waybar|desktop
waybar/nightlight.sh|waybar/nightlight.sh|waybar|desktop
LINKS
}
