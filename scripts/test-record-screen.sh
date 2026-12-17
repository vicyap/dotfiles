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

# Track 1 is the mix, track 2 the mic, track 3 system audio.
jq -e '.AuxAudioDevice1.mixers == 3
    and ([.sources[] | select(.id == "screen_capture") | .mixers] == [5])' \
    "$config/Record_Screen.json" >/dev/null
grep -qx 'RecTracks=7' "$config/basic.ini"
jq -e '.modules."scripts-tool" == [{"path": "/etc/record-screen/split-audio.lua", "settings": {}}]' \
    "$config/Record_Screen.json" >/dev/null
jq empty "$config/recordEncoder.json"
printf '  ok usage error and tracked OBS config\n'

if command -v ffmpeg >/dev/null && command -v ffprobe >/dev/null; then
    # One video and three audio tracks, as OBS records them.
    video="$tmp/rec/obs_test.mp4"
    mkdir -p "$tmp/rec"
    ffmpeg -v error -f lavfi -i testsrc=size=64x48:duration=1 \
        -f lavfi -i sine=frequency=300:duration=1 \
        -f lavfi -i sine=frequency=500:duration=1 \
        -f lavfi -i sine=frequency=700:duration=1 \
        -map 0 -map 1 -map 2 -map 3 -c:a aac "$video"
    bash "$helper" save-audio "$video"
    for role in mix mic system-audio; do
        [[ "$(ffprobe -v error -show_entries stream=codec_type -of csv=p=0 \
            "$tmp/rec/obs_test_$role.m4a")" == audio ]]
    done
    [[ ! -e "$tmp/rec/obs_test_audio-error.txt" ]]
    # A file with too few audio tracks leaves an error file beside it.
    ffmpeg -v error -f lavfi -i testsrc=size=64x48:duration=1 "$tmp/rec/short.mp4"
    expect_failure '' save-audio "$tmp/rec/short.mp4"
    [[ -s "$tmp/rec/short_audio-error.txt" ]]
    printf '  ok save-audio writes one file per track\n'
else
    printf '  skip save-audio check: ffmpeg is not installed\n'
fi

if pgrep -xq OBS; then
    printf '  skip install and start checks: OBS is running\n'
    exit 0
fi

# Without the installed collection, start stops before opening OBS.
expect_failure 'Record_Screen.json' start

mkdir -p "$obs"
printf '[General]\nConfirmOnExit=true\nOther=1\n\n[BasicWindow]\nSysTrayEnabled=false\n' >"$obs/user.ini"
bash "$helper" install "$config"
bash "$helper" install "$config"
cmp "$config/Record_Screen.json" "$obs/basic/scenes/Record_Screen.json"
cmp "$config/basic.ini" "$obs/basic/profiles/Record_Screen/basic.ini"
cmp "$config/recordEncoder.json" "$obs/basic/profiles/Record_Screen/recordEncoder.json"
expect_user_ini $'[General]\nConfirmOnExit=false\nOther=1\n\n[BasicWindow]\nSysTrayEnabled=false'

rm "$obs/user.ini"
bash "$helper" install "$config"
expect_user_ini $'[General]\nConfirmOnExit=false'
printf '  ok install copies the config and turns off the exit confirmation\n'
