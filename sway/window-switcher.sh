#!/bin/sh

selection=$(swaymsg -t get_tree | jq -r '
    .. | objects | select(.type? == "workspace") |
    .name as $ws |
    .. | objects |
    select(.app_id? != null or .window? != null) |
    "\(.id)\t[\($ws)] \(.app_id // .window_properties.class // "Unknown") — \(.name)"
' | fuzzel --dmenu --only-match --with-nth=2 \
    --width=100 --prompt="Window: ") || exit 0

id=$(printf '%s\n' "$selection" | cut -f1)

[ -n "$id" ] && swaymsg "[con_id=$id] focus"
