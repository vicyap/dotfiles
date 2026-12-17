#!/usr/bin/env bash
set -euo pipefail

export PATH=/usr/bin:/bin:/usr/sbin:/sbin
obs="$HOME/Library/Application Support/obs-studio"
collection="$obs/basic/scenes/Record_Screen.json"
profile="$obs/basic/profiles/Record_Screen"
name='Record Screen'

fail() {
    printf '%s\n' "$*" >&2
    exit 1
}

obs_running() {
    pgrep -xq -U "$(id -u)" OBS
}

# Quitting OBS stops and saves its recording. This is OBS's Quit menu item.
quit_obs() {
    local attempt
    osascript -l JavaScript -e 'ObjC.import("AppKit");
$.NSRunningApplication.runningApplicationsWithBundleIdentifier("com.obsproject.obs-studio").js.forEach((app) => app.terminate);' >/dev/null
    for ((attempt = 0; attempt < 60; attempt++)); do
        obs_running || return 0
        sleep 1
    done
    fail 'OBS did not quit. Quit it from its Dock icon, then try again.'
}

main_display_uuid() {
    osascript -l JavaScript -e 'ObjC.import("ApplicationServices");
ObjC.castRefToObject($.CFUUIDCreateString(null, $.CGDisplayCreateUUIDFromDisplayID($.CGMainDisplayID()))).js'
}

# OBS records black without a display ID. OBS rewrites the collection when it
# quits, so this runs only while it is closed.
capture_main_display() {
    local uuid tmp
    uuid="$(main_display_uuid)" || fail 'Could not find the main display.'
    tmp="$(mktemp "$collection.XXXXXX")"
    if ! jq --arg uuid "$uuid" \
        '(.sources[] | select(.id == "screen_capture") | .settings.display_uuid) = $uuid' \
        "$collection" >"$tmp"; then
        rm -f "$tmp"
        fail 'Could not set the main display in the Record Screen scene.'
    fi
    chmod 644 "$tmp"
    mv "$tmp" "$collection"
}

# Runs only while OBS is closed.
start() {
    # OBS falls back to its last collection and profile when the named ones are missing.
    [[ -f "$collection" && -f "$profile/basic.ini" ]] \
        || fail 'Record Screen is not set up in OBS. Run dotfiles pull, then try again.'
    # With OBS closed, any crash marker is stale. OBS would ask about safe mode
    # before starting, and the recording would wait on that dialog.
    rm -f "$obs/.sentinel"/run_*
    capture_main_display
    # Not --minimize-to-tray: OBS 33.0.3 started that way crashes when it quits.
    open -b com.obsproject.obs-studio --args \
        --collection "$name" --profile "$name" --startrecording
}

# Sets key=value in [section] of an INI file, adding the section or key when missing.
set_ini() {
    local file="$1" section="$2" key="$3" value="$4" tmp
    touch "$file"
    tmp="$(mktemp "$file.XXXXXX")"
    awk -v section="[$section]" -v key="$key" -v line="$key=$value" '
        $0 == section { inside = 1; print; next }
        /^\[/ { if (inside && !done) { print line; done = 1 } inside = 0 }
        inside && index($0, key "=") == 1 { if (!done) print line; done = 1; next }
        { print }
        END { if (!done) { if (!inside) print section; print line } }
    ' "$file" >"$tmp"
    chmod 644 "$tmp"
    mv "$tmp" "$file"
}

# OBS writes its settings back when it quits, so a copy made while it runs
# would be lost.
install_config() {
    local source="$1"
    if obs_running; then
        printf 'OBS is running, so Record Screen was not updated. Quit OBS and run dotfiles pull again.\n' >&2
        return 0
    fi
    mkdir -p "$obs/basic/scenes" "$profile"
    install -m 644 "$source/Record_Screen.json" "$collection"
    install -m 644 "$source/basic.ini" "$source/recordEncoder.json" "$profile/"
    # The stop click quits OBS, which would otherwise ask to confirm.
    set_ini "$obs/user.ini" General ConfirmOnExit false
}

usage() {
    fail 'Usage: helper toggle | status | install CONFIG_DIR'
}

case "${1:-}" in
    toggle)
        [[ $# == 1 ]] || usage
        if obs_running; then
            quit_obs
        else
            start
        fi
        ;;
    status)
        [[ $# == 1 ]] || usage
        if obs_running; then
            echo open
        else
            echo closed
        fi
        ;;
    install)
        [[ $# == 2 && -d "$2" ]] || usage
        install_config "$2"
        ;;
    *) usage ;;
esac
