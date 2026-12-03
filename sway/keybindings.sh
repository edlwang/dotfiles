#!/bin/sh

awk '
function format_keys(key, parts, n, i, result) {
    n = split(key, parts, "[+]")
    for (i = 1; i <= n; i++) {
        if (parts[i] in vars)
            parts[i] = vars[parts[i]]

        if (parts[i] == "Mod4") parts[i] = "Super"
        if (parts[i] == "Mod1") parts[i] = "Alt"
        if (length(parts[i]) == 1)
            parts[i] = toupper(parts[i])

        result = result (i > 1 ? "+" : "") parts[i]
    }
    return result
}

$1 == "set" {
    vars[$2] = $3
}

$1 == "mode" {
    context = $2
    gsub(/"/, "", context)
    sub(/^\$mode_/, "", context)
    context = toupper(substr(context, 1, 1)) substr(context, 2)
}

$1 == "}" {
    context = ""
}

$1 == "bindsym" || $1 == "bindcode" {
    i = 2
    while ($i ~ /^--/) i++

    key = format_keys($i)
    if (context != "") key = context ": " key

    action = $(++i)
    for (i++; i <= NF; i++)
        action = action " " $i

    if (action == "exec $term") action = "Launch terminal"
    if (action == "exec $menu") action = "Launch application menu"

    printf "%-32s %s\n", key, action
}
' "${XDG_CONFIG_HOME:-$HOME/.config}/sway/config" |
    fuzzel --dmenu --only-match --width=100 --prompt="Keybindings: " >/dev/null
