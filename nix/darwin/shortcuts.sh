#!/usr/bin/env bash
# Imports each SOURCE_DIR/NAME.cherri as the shortcut NAME when Shortcuts has
# none by that name. Shortcuts asks before every import, so this compiles and
# signs the shortcut with Cherri and opens its Add Shortcut dialog. A shortcut
# that is already there is left alone, even when its source changed. A failure
# warns instead of failing activation; the next dotfiles pull tries again.
set -euo pipefail

export PATH=/usr/bin:/bin:/usr/sbin:/sbin
cache="$HOME/Library/Caches/dotfiles-shortcuts"

warn() {
    printf 'Shortcuts: %s\n' "$*" >&2
}

if [[ $# != 2 ]]; then
    warn 'Usage: shortcuts SOURCE_DIR CHERRI'
    exit 1
fi
source_dir="$1"
cherri="$2"

if ! installed="$(shortcuts list)"; then
    warn 'Could not list your shortcuts, so none were imported.'
    exit 0
fi

mkdir -p "$cache"
for source in "$source_dir"/*.cherri; do
    [[ -f "$source" ]] || continue
    name="$(basename "$source" .cherri)"
    if grep -Fxq "$name" <<<"$installed"; then
        continue
    fi
    # Cherri writes an unsigned copy beside the source, and the store is read-only.
    install -m 644 "$source" "$cache/$name.cherri"
    shortcut="$cache/$name.shortcut"
    if ! (cd "$cache" && "$cherri" "$cache/$name.cherri" --no-ansi "--output=$shortcut") >"$cache/$name.log" 2>&1; then
        warn "$name did not compile. See $cache/$name.log."
        continue
    fi
    open "$shortcut"
    printf 'Shortcuts: click Add Shortcut to import %s.\n' "$name"
done
