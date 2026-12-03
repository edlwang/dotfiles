#!/bin/sh

cd "$HOME" || exit 1

selection=$(fd --color never --type f --type d |
    fuzzel --dmenu --only-match --width=100 --lines=20 \
        --prompt="Find file: ") || exit 0

[ -n "$selection" ] && xdg-open "$HOME/$selection"
