#!/usr/bin/env bash
# sway-lock-utils

lock() {
    # Colors come from an untracked symlink managed by darkman
    # ({dark,light}-mode.d/swaylock.sh), which points at the static,
    # tracked colors-mocha.sh or colors-frappe.sh. This keeps
    # ~/.config/swaylock/config itself fully static (structural options
    # only) - only CLI color flags change between themes.
    local colorScript=~/.local/state/theme/swaylock-colors.sh
    local -a colorFlags=()
    # shellcheck disable=SC1090
    [ -r "$colorScript" ] && source "$colorScript" && colorFlags=("${SWAYLOCK_COLOR_FLAGS[@]}")

    # KeePassXC's "lock on session lock" never fires: swaylock sends no
    # logind/ScreenSaver signal. Lock its databases explicitly; guarded so
    # a screen lock never launches KeePassXC when it is not running, and
    # time-limited so a hung KeePassXC can never delay the screen lock.
    pgrep -xu "$USER" keepassxc >/dev/null && timeout 3 keepassxc --lock

    # No '&': swaylock -f daemonizes only AFTER the lock is established, so
    # callers (lock-blank, before-sleep) can rely on input being captured
    # the moment this returns.
    pidof swaylock || swaylock -f -s fill -c 000000 "${colorFlags[@]}" "$@"
}

swayDpms() {
	DPMS="${1:-on}"
	DISP="${2:-*}"
	currentDPMS="$(swaymsg -t get_outputs | jq -r '.[0]'.dpms)"
	[ "$dpms" != "$currentDPMS" ] && swaymsg "output $DISP DPMS $DPMS"
}

case "$1" in
    lock)
        shift
        lock "$@"
        ;;
    logout)
        swaymsg exit
        ;;
    suspend)
        systemctl suspend && lock
        ;;
    hibernate)
        systemctl hibernate && lock
        ;;
    reboot)
        systemctl reboot
        ;;
    shutdown)
        systemctl poweroff
        ;;
    blank)
        swayDpms off
        ;;
    lock-blank)
        # Lock first, blank after: the screen must never look locked (dark)
        # without actually being locked.
        lock && swayDpms off
        ;;
    unblank)
        swayDpms on
        ;;
    *)
        lock
        ;;
esac

exit 0
