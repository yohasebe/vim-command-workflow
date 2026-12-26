#!/bin/sh
# Run every command in Neovim: test/run.sh
set -e
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
osascript -l JavaScript "$root/test/tokens.js" "$root" > "$work/keys.json"
cd "$work"
nvim --clean --headless -c "luafile $root/test/commands.lua" "$work/keys.json" "$root/workflow/compiled/en_us.json" 2> "$work/messages"
