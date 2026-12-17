#!/usr/bin/env bash
set -euo pipefail

# The Nix build puts ffmpeg and jq first in PATH; the rest are macOS tools.
export PATH="$PATH:/usr/bin:/bin:/usr/sbin:/sbin"
obs="$HOME/Library/Application Support/obs-studio"
collection="$obs/basic/scenes/Record_Screen.json"
profile="$obs/basic/profiles/Record_Screen"

obs_running() {
    pgrep -xq -U "$(id -u)" OBS
}

# Quits any open OBS, which saves its recording, then starts a new recording.
start() {
    local uuid tmp
    # OBS's Quit menu item. OBS must be gone before it can start again.
    osascript -l JavaScript -e 'ObjC.import("AppKit");
$.NSRunningApplication.runningApplicationsWithBundleIdentifier("com.obsproject.obs-studio").js.forEach((app) => app.terminate);' >/dev/null
    while obs_running; do
        sleep 1
    done
    # A crash marker would make OBS ask about safe mode before recording.
    rm -f "$obs/.sentinel"/run_*
    # OBS records black without a display ID. It rewrites the collection when it
    # quits, so this runs while it is closed.
    uuid="$(osascript -l JavaScript -e 'ObjC.import("ApplicationServices");
ObjC.castRefToObject($.CFUUIDCreateString(null, $.CGDisplayCreateUUIDFromDisplayID($.CGMainDisplayID()))).js')"
    tmp="$(mktemp)"
    jq --arg uuid "$uuid" '(.sources[] | select(.id == "screen_capture") | .settings.display_uuid) = $uuid' \
        "$collection" >"$tmp"
    mv "$tmp" "$collection"
    # Not --minimize-to-tray: OBS 33.0.3 started that way crashes when it quits.
    open -b com.obsproject.obs-studio --args \
        --collection 'Record Screen' --profile 'Record Screen' --startrecording
}

# OBS's Record Screen script runs this in the background when a recording
# starts. OBS creates the file just after that and closes it when the recording
# ends, however it ends. Then each audio track is copied beside it, in the
# track order set in basic.ini. A failure leaves its error in a text file there.
save_audio() {
    local video="$1" base="${1%.*}"
    while [[ ! -e "$video" ]] || lsof -a -c OBS -t -- "$video" >/dev/null 2>&1; do
        sleep 2
    done
    ffmpeg -nostdin -v error -y -i "$video" \
        -map 0:a:0 -c copy "${base}_mix.m4a" \
        -map 0:a:1 -c copy "${base}_mic.m4a" \
        -map 0:a:2 -c copy "${base}_system-audio.m4a" 2>"${base}_audio-error.txt"
    rm "${base}_audio-error.txt"
}

# OBS writes its settings back when it quits, so a copy made while it runs
# would be lost.
install_config() {
    local source="$1" ini="$obs/user.ini" tmp
    if obs_running; then
        echo 'OBS is running, so Record Screen was not updated. Quit OBS and run dotfiles pull again.' >&2
        return 0
    fi
    mkdir -p "$obs/basic/scenes" "$profile"
    install -m 644 "$source/Record_Screen.json" "$collection"
    install -m 644 "$source/basic.ini" "$source/recordEncoder.json" "$profile/"
    # A click quits an open OBS, which would otherwise ask to confirm.
    touch "$ini"
    grep -qx '\[General\]' "$ini" || echo '[General]' >>"$ini"
    tmp="$(mktemp)"
    awk '!/^ConfirmOnExit=/; $0 == "[General]" { print "ConfirmOnExit=false" }' "$ini" >"$tmp"
    mv "$tmp" "$ini"
}

case "${1:-}" in
    start) start ;;
    save-audio) save_audio "$2" ;;
    install) install_config "$2" ;;
    *)
        echo 'Usage: helper start | save-audio RECORDING | install CONFIG_DIR' >&2
        exit 1
        ;;
esac
