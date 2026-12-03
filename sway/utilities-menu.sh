#!/bin/sh

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/sway"

choice=$(printf '%s\n' "Keybinding finder" "File finder" "Sway tree" |
    fuzzel --dmenu --only-match --prompt="Utilities: ") || exit 0

case "$choice" in
    "Keybinding finder")
        exec "$config_dir/keybindings.sh"
        ;;
    "File finder")
        exec "$config_dir/file-finder.sh"
        ;;
    "Sway tree")
        exec "$config_dir/tree-viewer.sh"
        ;;
esac
