#!/usr/bin/env bash
#
# dual-audio — play audio through TWO output devices at the same time on Linux.
#
# Typical use case: two people sharing one laptop — one on a Bluetooth
# headset, one on a wired (USB or 3.5mm) headset — both hearing the same
# movie / song from the browser.
#
# Works on PipeWire (via pipewire-pulse) and PulseAudio.
# Requires: pactl (pulseaudio-utils) and pw-link (pipewire-bin / pipewire).
#
# Usage:
#   dual-audio.sh on  [SINK_A SINK_B]   start dual output (auto-detects BT + wired if no args)
#   dual-audio.sh off                   stop dual output, back to normal
#   dual-audio.sh list                  list available output devices (sinks)
#   dual-audio.sh status                show current state
#
set -euo pipefail

VIRTUAL_SINK="dual_audio"
VIRTUAL_DESC="Dual_Audio (both headsets)"

die() { echo "dual-audio: error: $*" >&2; exit 1; }

need() { command -v "$1" >/dev/null 2>&1 || die "'$1' not found. Install it: sudo apt install pulseaudio-utils pipewire-bin"; }

sink_names() {
    pactl list short sinks | awk '{print $2}' | grep -v "^${VIRTUAL_SINK}$" || true
}

list_sinks() {
    echo "Available output devices (use the NAME column as argument):"
    echo
    pactl list sinks | awk '
        /^[[:space:]]*Name: /        { name=$2 }
        /^[[:space:]]*Description: / { desc=$0; sub(/^[[:space:]]*Description: /, "", desc); printf "  %s\n      -> %s\n", name, desc }
    '
}

auto_pick() {
    # First Bluetooth sink
    BT=$(sink_names | grep -m1 '^bluez' || true)
    # First non-Bluetooth sink, preferring USB devices over built-in speakers
    WIRED=$(sink_names | grep -v '^bluez' | grep -m1 'usb' || true)
    [ -n "$WIRED" ] || WIRED=$(sink_names | grep -vm1 '^bluez' || true)
    [ -n "$BT" ]    || die "no Bluetooth audio device found. Connect your BT headset first."
    [ -n "$WIRED" ] || die "no wired/USB audio device found. Plug in your wired headset first."
    SINK_A="$BT"
    SINK_B="$WIRED"
}

is_loaded() {
    pactl list short modules | grep module-null-sink | grep -q "sink_name=${VIRTUAL_SINK}"
}

link_channels() {
    local dst="$1"
    pw-link "${VIRTUAL_SINK}:monitor_FL" "${dst}:playback_FL"
    pw-link "${VIRTUAL_SINK}:monitor_FR" "${dst}:playback_FR"
}

cmd_on() {
    need pactl; need pw-link

    if [ $# -ge 2 ]; then
        SINK_A="$1"; SINK_B="$2"
        sink_names | grep -qx "$SINK_A" || die "sink not found: $SINK_A (run 'dual-audio.sh list')"
        sink_names | grep -qx "$SINK_B" || die "sink not found: $SINK_B (run 'dual-audio.sh list')"
    else
        auto_pick
    fi

    if ! is_loaded; then
        pactl load-module module-null-sink sink_name=${VIRTUAL_SINK} \
            sink_properties=device.description="${VIRTUAL_DESC}" >/dev/null
        sleep 1
    fi
    pactl set-default-sink ${VIRTUAL_SINK}

    # Wire the virtual sink's monitor output into both real devices.
    link_channels "$SINK_A" || die "could not link to $SINK_A"
    link_channels "$SINK_B" || die "could not link to $SINK_B"

    echo "dual-audio: ON"
    echo "  output 1: $SINK_A"
    echo "  output 2: $SINK_B"
    echo
    echo "Play anything now — it comes out of both devices."
    echo "Tip: if one device sounds delayed (echo), see README section 'Fixing the Bluetooth delay'."
}

cmd_off() {
    need pactl
    local id
    id=$(pactl list short modules | grep module-null-sink | grep "sink_name=${VIRTUAL_SINK}" | awk '{print $1}' || true)
    if [ -n "$id" ]; then
        pactl unload-module "$id"
        echo "dual-audio: OFF (virtual sink removed, links dropped)"
    else
        echo "dual-audio: already off"
    fi
}

cmd_status() {
    if is_loaded; then
        echo "dual-audio: ON"
        pw-link -l 2>/dev/null | grep -A2 "${VIRTUAL_SINK}:monitor" || true
    else
        echo "dual-audio: OFF"
    fi
}

case "${1:-}" in
    on)     shift; cmd_on "$@" ;;
    off)    cmd_off ;;
    list)   need pactl; list_sinks ;;
    status) cmd_status ;;
    *)
        sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
        exit 1
        ;;
esac
