#!/bin/bash

# Read JSON input from stdin
input=$(cat)

# Segments are joined by two spaces and wrapped onto a new line, whole, when
# the next one would not fit in the terminal (narrow clients such as a phone).
# Claude Code sets COLUMNS; it cuts a line within 4 columns of the edge.
max_width=$((${COLUMNS:-200} - 4))
line_width=0
# segment <visible width> <rendered text>
segment() {
    if ((line_width == 0)); then
        :
    elif ((line_width + 2 + $1 > max_width)); then
        printf '\n'
        line_width=0
    else
        printf '  '
        line_width=$((line_width + 2))
    fi
    printf '%s' "$2"
    line_width=$((line_width + $1))
}

# Hostname (bright green), except inside Rex, which already shows the host;
# user and branch are omitted as redundant.
if [ -z "$REX_BLOCK" ]; then
    host=$(hostname -s)
    segment ${#host} "$(printf '\033[01;92m%s\033[00m' "$host")"
fi

# Location (bright blue): repo name, plus ":<worktree>" inside a linked
# worktree; the directory name outside a git repo.
top=$(git --no-optional-locks rev-parse --show-toplevel 2>/dev/null)
if [ -n "$top" ]; then
    common=$(git --no-optional-locks rev-parse --path-format=absolute --git-common-dir)
    main=$(dirname "$common")
    location=$(basename "$main")
    if [ "$top" != "$main" ]; then
        # Below 80 columns the worktree name alone stands in for repo:worktree.
        if ((max_width < 76)); then
            location=$(basename "$top")
        else
            location="$location:$(basename "$top")"
        fi
    fi
else
    location=$(basename "$PWD")
fi
segment ${#location} "$(printf '\033[01;94m%s\033[00m' "$location")"

# Model, context USED percentage, and rate limit usage from JSON input.
# One jq call emits one field per line; a separate `read` per field preserves
# empty lines. A value that is still null at session start (e.g. rate limits
# before they load) stays in its own field instead of collapsing and shifting a
# reset timestamp into a percentage slot, which an IFS=$'\t' split would do.
{
    IFS= read -r model
    IFS= read -r ctx
    IFS= read -r seven_pct
    IFS= read -r seven_resets
} < <(
    echo "$input" | jq -r '
        (.model.display_name // ""),
        (.context_window.used_percentage // ""),
        (.rate_limits.seven_day.used_percentage // ""),
        (.rate_limits.seven_day.resets_at // "")
    ' 2>/dev/null
)

# A usable percentage is numeric and within 0-100, so a raw reset timestamp can
# never be rendered as a "1783638000%".
is_pct() { [[ $1 =~ ^[0-9]+(\.[0-9]+)?$ ]] && ((${1%.*} <= 100)); }
# A usable reset time is a positive integer (unix epoch seconds).
is_epoch() { [[ $1 =~ ^[0-9]+$ ]]; }

# Rounded percentage, e.g. 42.6 -> 43.
round() { printf '%.0f' "$1"; }

# Color a percentage by level: bright green below 80, yellow below 95, red beyond.
pct() {
    local n color=92
    printf -v n '%.0f' "$1"
    ((n >= 80)) && color=93
    ((n >= 95)) && color=91
    printf '\033[0;%sm%s%%\033[0m' "$color" "$n"
}

# Model name (bright cyan), without a parenthesized suffix such as
# " (1M context)".
model=${model%% (*}
if [ -n "$model" ]; then
    segment ${#model} "$(printf '\033[01;96m%s\033[00m' "$model")"
fi

# Context USED percentage
if is_pct "$ctx"; then
    n=$(round "$ctx")
    # Emoji are two columns wide.
    segment $((2 + 1 + ${#n} + 1)) "🪟 $(pct "$ctx")"
fi

# Seven-day rate limit usage from the built-in rate_limits field (available for
# Claude.ai subscribers), once it reports a sane percentage.
now=$(date +%s)
# Two largest units: 2d10h, 3h6m, 42m.
format_duration() {
    local s=$1
    ((s < 0)) && s=0
    local d=$((s / 86400)) h=$(((s % 86400) / 3600)) m=$(((s % 3600) / 60))
    if ((d > 0)); then
        printf '%dd%dh' "$d" "$h"
    elif ((h > 0)); then
        printf '%dh%dm' "$h" "$m"
    else
        printf '%dm' "$m"
    fi
}
reset_label() {
    is_epoch "$1" || {
        printf '?'
        return
    }
    format_duration $(($1 - now))
}
if is_pct "$seven_pct"; then
    n=$(round "$seven_pct")
    label=$(reset_label "$seven_resets")
    # Emoji are two columns wide.
    segment $((2 + 1 + ${#n} + 2 + ${#label})) "📅 $(pct "$seven_pct") $label"
fi
