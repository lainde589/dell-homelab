#!/bin/bash
# ==============================================================================
# sfx.sh - System Sound Effects Manager & Event Daemon
# Handles manual playback, PAM SSH hooks, and real-time hardware/network events.
# ==============================================================================

export PATH="/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

# Resolve actual script directory even when invoked via symlink or root
SCRIPT_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
SOUNDS_DIR="$(dirname "$SCRIPT_DIR")/sounds"
LOCK_FILE="/var/lock/sfx/sfx.lock"

# Play a specific .ogg sound file exclusively using flock to prevent overlap
play_sound() {
    local event="$1"
    local file="$SOUNDS_DIR/${event}.ogg"

    [ -f "$file" ] || exit 1

    # Ensure lock directory exists (required after reboot since /var/lock is tmpfs)
    umask 000
    mkdir -p "$(dirname "$LOCK_FILE")" 2>/dev/null

    (
        flock -x 200
        ogg123 -q -d alsa "$file" 2>/dev/null
    ) 200>"$LOCK_FILE"
}

# Monitor network interface link state changes (UP/DOWN)
watch_network() {
    # Wait for boot and network initialization to settle before monitoring
    sleep 20

    ip monitor link | grep --line-buffered -E "(wlp|enp|eth|wlan).*state (UP|DOWN)" | while read -r line; do
        if echo "$line" | grep -q "state DOWN"; then
            play_sound "internet-lost" &
        elif echo "$line" | grep -q "state UP"; then
            [ -f "$SOUNDS_DIR/connected.ogg" ] && play_sound "connected" &
        fi
    done
}

# Monitor physical USB device connections and disconnections
# Filtering by usb/usb_device prevents duplicate triggers from sub-interfaces
watch_usb() {
    udevadm monitor --udev --subsystem-match=usb/usb_device | grep --line-buffered -E "^UDEV.*(add|remove)" | while read -r line; do
        if echo "$line" | grep -q " add "; then
            play_sound "device-added" &
        elif echo "$line" | grep -q " remove "; then
            play_sound "device-removed" &
        fi
    done
}

# Monitor AC adapter plug/unplug events and battery charge thresholds
watch_power() {
    local ac_file bat_dir prev_ac="" prev_bat_state=""
    ac_file=$(ls /sys/class/power_supply/AC*/online /sys/class/power_supply/ADP*/online 2>/dev/null | head -n 1)
    bat_dir=$(ls -d /sys/class/power_supply/BAT* 2>/dev/null | head -n 1)

    [ -n "$ac_file" ] && prev_ac=$(cat "$ac_file" 2>/dev/null)

    udevadm monitor --udev --subsystem-match=power_supply | grep --line-buffered "^UDEV.*change" | while read -r _; do
        # Check AC power state
        if [ -n "$ac_file" ]; then
            local cur_ac
            cur_ac=$(cat "$ac_file" 2>/dev/null)
            if [ "$cur_ac" != "$prev_ac" ]; then
                prev_ac="$cur_ac"
                if [ "$cur_ac" = "1" ]; then
                    play_sound "power-plug" &
                else
                    play_sound "power-unplug" &
                fi
            fi
        fi

        # Check battery level thresholds (with hysteresis to avoid repeat spam)
        if [ -n "$bat_dir" ]; then
            local cap status
            cap=$(cat "$bat_dir/capacity" 2>/dev/null)
            status=$(cat "$bat_dir/status" 2>/dev/null)

            if [ "$cap" -ge 99 ] && [ "$status" = "Full" ] && [ "$prev_bat_state" != "full" ]; then
                prev_bat_state="full"
                play_sound "battery-full" &
            elif [ "$cap" -le 20 ] && [ "$status" = "Discharging" ] && [ "$prev_bat_state" != "low" ]; then
                prev_bat_state="low"
                play_sound "battery-low" &
            elif [ "$cap" -gt 25 ] && [ "$cap" -lt 95 ]; then
                prev_bat_state="normal"
            fi
        fi
    done
}

# Start all background event watchers and clean up child processes on exit
run_daemon() {
    trap 'kill 0' EXIT
    watch_network &
    watch_usb &
    watch_power &
    wait
}

# Handle SSH login/logout events triggered by PAM (pam_exec.so)
handle_ssh() {
    case "$PAM_TYPE" in
        open_session)  setsid -f /usr/local/bin/sfx play ssh-login >/dev/null 2>&1 ;;
        close_session) setsid -f /usr/local/bin/sfx play ssh-logout >/dev/null 2>&1 ;;
    esac
}

# Main CLI entry point
case "$1" in
    play)   play_sound "$2" ;;
    daemon) run_daemon ;;
    ssh)    handle_ssh ;;
    *)      echo "Usage: sfx {play <event> | daemon | ssh}" >&2; exit 1 ;;
esac
