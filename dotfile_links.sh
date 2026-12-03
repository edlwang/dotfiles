# Shared by setup and doctor. The callback receives the repository
# source, installed destination, and optional backup subdirectory.
for_each_dotfile_link() {
    local callback="$1" config_dir="${XDG_CONFIG_HOME:-$HOME/.config}"
    local source destination backup_subdir

    # Fields are repo path, destination, and backup subdirectory.
    # ~/ is relative to HOME; other destinations are relative to the XDG config
    # directory. An empty third field uses the backup root.
    # Waybar prefers config to config.jsonc.
    while IFS='|' read -r source destination backup_subdir <&3; do
        case "$destination" in
            '~/'*) destination="$HOME/${destination#\~/}" ;;
            *) destination="$config_dir/$destination" ;;
        esac
        "$callback" "$DOTFILES_PATH/$source" "$destination" "$backup_subdir"
    done 3<<'LINKS'
shellenv|~/.shellenv|
profile|~/.profile|
environment.d/ssh-agent.conf|environment.d/ssh-agent.conf|environment.d
bashrc|~/.bashrc|
bash_profile|~/.bash_profile|
nvim|nvim|
wezterm|wezterm|
bash_aliases|~/.bash_aliases|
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
sway/config|sway/config|
sway/file-finder.sh|sway/file-finder.sh|sway
sway/keybindings.sh|sway/keybindings.sh|sway
sway/power-menu.sh|sway/power-menu.sh|sway
sway/tree-viewer.sh|sway/tree-viewer.sh|sway
sway/utilities-menu.sh|sway/utilities-menu.sh|sway
sway/window-switcher.sh|sway/window-switcher.sh|sway
swaylock/config|swaylock/config|swaylock
fuzzel/fuzzel.ini|fuzzel/fuzzel.ini|
fcitx5/conf/waylandim.conf|fcitx5/conf/waylandim.conf|fcitx5/conf
nmtui/palette|nmtui/palette|nmtui
swaync/config.json|swaync/config.json|swaync
swaync/style.css|swaync/style.css|swaync
waybar/config.jsonc|waybar/config|waybar
waybar/style.css|waybar/style.css|waybar
waybar/gpu.py|waybar/gpu.py|waybar
waybar/nightlight.sh|waybar/nightlight.sh|waybar
LINKS
}
