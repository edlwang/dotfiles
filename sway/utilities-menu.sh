#!/bin/sh

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/sway"

choice=$(printf '%s\n' "Keybinding finder" |
    fuzzel --dmenu --only-match --prompt="Utilities: ") || exit 0

case "$choice" in
    "Keybinding finder")
        exec "$config_dir/keybindings.sh"
        ;;
esac
