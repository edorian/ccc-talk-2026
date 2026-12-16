#!/usr/bin/env bash
set -eu

chrome_app="/Applications/Google Chrome.app"
profile_dir="$HOME/presentation-chrome-profile"
talks_dir="$(realpath -- $(pwd))"
presentation="$talks_dir/Fixing PHP2Shell - A retrospective - CCC Hamburg 2026"

if [[ -d "$presentation" ]]; then
    presentation="$presentation/index.html"
fi

if [[ ! -f "$presentation" ]]; then
    printf 'No presentation found at: %s\n' "$presentation" >&2
    exit 1
fi

presentation="$(realpath -- "$presentation")"
case "$presentation" in
    "$talks_dir"/*) ;;
    *)
        printf 'Presentation must be inside: %s\n' "$talks_dir" >&2
        exit 1
        ;;
esac

if [[ ! -d "$chrome_app" ]]; then
    printf 'Google Chrome was not found at: %s\n' "$chrome_app" >&2
    exit 1
fi

open -na "$chrome_app" --args \
    --user-data-dir="$profile_dir" \
    --allow-file-access-from-files \
    "$presentation"

