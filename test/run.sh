#!/bin/sh
# Run every command in Neovim: test/run.sh
set -e
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
osascript -l JavaScript "$root/test/tokens.js" "$root" > "$work/keys.json"
cd "$work"
export HOME="$work" XDG_CONFIG_HOME="$work" XDG_DATA_HOME="$work" XDG_STATE_HOME="$work" XDG_CACHE_HOME="$work"
if ! nvim -n --clean --headless -c "lua local ok, err = xpcall(dofile, debug.traceback, '$root/test/commands.lua')
  if not ok then io.stderr:write(err, '\\n') vim.cmd('cquit') end" \
  "$work/keys.json" "$root/workflow/compiled/en_us.json" 2> "$work/messages"; then
  tail -n 20 "$work/messages" >&2
  exit 1
fi
