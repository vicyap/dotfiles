#!/usr/bin/env bash
# Builds Keep Awake.app from SOURCE_DIR and installs it in ~/Applications.
# Home Manager activation runs this as the user, so codesign can use the Apple
# Development certificate in the login keychain. A failed build warns instead
# of failing activation; the next switch tries again.
set -euo pipefail

export PATH=/usr/bin:/bin:/usr/sbin:/sbin
app="$HOME/Applications/Keep Awake.app"
cache="$HOME/Library/Caches/keep-awake"
log="$cache/build.log"

warn() {
    printf 'Keep Awake: %s\n' "$*" >&2
}

if [[ $# != 2 ]]; then
    warn 'Usage: keep-awake SOURCE_DIR XCODEGEN'
    exit 1
fi
source_dir="$1"
xcodegen="$2"

# SOURCE_DIR is a Nix store path, so the same path means the same source.
if [[ -d "$app" && "$(cat "$cache/source" 2>/dev/null)" == "$source_dir" ]]; then
    exit 0
fi

team="$(security find-certificate -c 'Apple Development' -p 2>/dev/null \
    | openssl x509 -noout -subject -nameopt multiline 2>/dev/null \
    | awk -F' = ' '/organizationalUnitName/ { print $2 }')" || true
if [[ -z "$team" ]]; then
    warn 'No Apple Development certificate in the login keychain, so the app was not built.'
    exit 0
fi

# A fixed copy keeps paths stable, so DerivedData can reuse earlier builds.
project="$cache/project"
rm -rf "$project"
mkdir -p "$cache"
cp -R "$source_dir" "$project"
chmod -R u+w "$project"
if ! "$xcodegen" generate --quiet --spec "$project/project.yml" >"$log" 2>&1 \
    || ! xcodebuild -quiet -project "$project/KeepAwake.xcodeproj" -scheme KeepAwake \
        -configuration Release -derivedDataPath "$cache/DerivedData" \
        DEVELOPMENT_TEAM="$team" build >>"$log" 2>&1; then
    warn "The app build failed. See $log."
    exit 0
fi

mkdir -p "$HOME/Applications"
rm -rf "$app"
ditto "$cache/DerivedData/Build/Products/Release/Keep Awake.app" "$app"
# ditto keeps the build's bundle date, which icon caches use to notice a new icon.
touch "$app"
/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "$app"
pluginkit -a "$app/Contents/PlugIns/KeepAwakeControl.appex"
printf '%s\n' "$source_dir" >"$cache/source"
printf 'Keep Awake: installed %s\n' "$app"
