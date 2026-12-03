#!/bin/sh

swaymsg -t get_tree | jq -r '
    def tree($depth):
        (
            ("  " * $depth) +
            .type + ": " + (.name // "(unnamed)") +
            " [" + (.layout // "none") + "]" +
            " (id: " + (.id | tostring) + ")" +
            (if .focused then " [focused]" else "" end)
        ),
        ((.nodes[]?, .floating_nodes[]?) | tree($depth + 1));

    tree(0)
' | fuzzel --dmenu --only-match --width=120 --lines=25 \
    --prompt="Sway tree: " >/dev/null
