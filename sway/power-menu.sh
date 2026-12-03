#!/bin/sh

confirm() {
    choice=$(printf '%s\n' No Yes |
        fuzzel --dmenu --only-match --lines=2 --select=No --prompt="$1? ") || return 1

    [ "$choice" = "Yes" ]
}

case "${1:-menu}" in
    menu)
        action=$(printf '%s\n' Lock Suspend Logout Reboot "Power off" |
            fuzzel --dmenu --only-match --lines=5 --prompt="System: ") || exit 0
        ;;
    logout)
        action=Logout
        ;;
    *)
        printf 'Usage: %s [menu [lock-command] | logout]\n' "$0" >&2
        exit 2
        ;;
esac

case "$action" in
    Lock)
        exec sh -c "${2:-swaylock -f}"
        ;;
    Suspend)
        exec systemctl suspend
        ;;
    Logout)
        confirm "Logout" && exec swaymsg exit
        ;;
    Reboot)
        confirm "Reboot" && exec systemctl reboot
        ;;
    "Power off")
        confirm "Power off" && exec systemctl poweroff
        ;;
esac

exit 0
