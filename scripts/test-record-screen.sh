#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != Darwin ]]; then
    printf '  skip: Record Screen runs only on macOS\n'
    exit 0
fi

repo="$(cd -P "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
export HOME="$tmp/home"
mkdir -p "$HOME"
helper="$repo/nix/darwin/record-screen.sh"
config="$repo/nix/darwin/record-screen"
obs="$HOME/Library/Application Support/obs-studio"

expect_failure() {
    local expected="$1"
    shift
    if bash "$helper" "$@" >"$tmp/output" 2>&1; then
        printf 'FAIL: command unexpectedly succeeded: %s\n' "$*" >&2
        exit 1
    fi
    if [[ "$(cat "$tmp/output")" != *"$expected"* ]]; then
        cat "$tmp/output" >&2
        exit 1
    fi
}

expect_user_ini() {
    if [[ "$(cat "$obs/user.ini")" != "$1" ]]; then
        printf 'FAIL: unexpected user.ini:\n' >&2
        cat "$obs/user.ini" >&2
        exit 1
    fi
}

expect_failure 'Usage:'
expect_failure 'Usage:' unknown
expect_failure 'Usage:' toggle extra
expect_failure 'Usage:' status extra
expect_failure 'Usage:' install
expect_failure 'Usage:' install "$tmp/missing"

# Track 1 is the mix, track 2 the mic, track 3 system audio.
jq -e '.AuxAudioDevice1.mixers == 3
    and ([.sources[] | select(.id == "screen_capture") | .mixers] == [5])' \
    "$config/Record_Screen.json" >/dev/null
grep -qx 'RecTracks=7' "$config/basic.ini"
jq empty "$config/recordEncoder.json"
printf '  ok usage errors and tracked OBS config\n'

if pgrep -xq OBS; then
    printf '  skip install and toggle checks: OBS is running\n'
    exit 0
fi

[[ "$(bash "$helper" status)" == closed ]]
expect_failure 'not set up in OBS' toggle

mkdir -p "$obs"
printf '[General]\nConfirmOnExit=true\nOther=1\n\n[BasicWindow]\nSysTrayEnabled=false\n' >"$obs/user.ini"
bash "$helper" install "$config"
bash "$helper" install "$config"
cmp "$config/Record_Screen.json" "$obs/basic/scenes/Record_Screen.json"
cmp "$config/basic.ini" "$obs/basic/profiles/Record_Screen/basic.ini"
cmp "$config/recordEncoder.json" "$obs/basic/profiles/Record_Screen/recordEncoder.json"
expect_user_ini $'[General]\nConfirmOnExit=false\nOther=1\n\n[BasicWindow]\nSysTrayEnabled=true'

rm "$obs/user.ini"
bash "$helper" install "$config"
expect_user_ini $'[General]\nConfirmOnExit=false\n[BasicWindow]\nSysTrayEnabled=true'
printf '  ok install copies the config and sets OBS app settings\n'
