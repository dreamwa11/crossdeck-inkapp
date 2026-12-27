#!/bin/sh
# Every test crossdeck-koreader has for its rules, run on this app's copy in Lua 5.5, and its
# comparisons with CrossDeck's own C++. Neither checkout is changed.
# Usage: tests/check_rules.sh /path/to/crossdeck-koreader /path/to/crossdeck
set -e
HERE=$(cd "$(dirname "$0")/.." && pwd)
PLUGIN=$(cd "${1:?path to a crossdeck-koreader checkout}" && pwd)
CROSSDECK=$(cd "${2:?path to a crossdeck checkout}" && pwd)
python3 -I "$HERE/tools/sync_rules.py" "$PLUGIN" --check
[ -x "$HERE/.lua/lua32" ] || "$HERE/tools/get_lua.sh"
export LUAJIT="$HERE/tests/lua.sh"
cd "$PLUGIN"
for bits in 64 32; do
  export LUA="$HERE/.lua/lua$bits"
  echo "Lua 5.5, $bits-bit:"
  for t in dice tools mythic dicelog tracks; do "$LUAJIT" "tests/${t}_test.lua"; done
  for t in oracle story tables mythic dicelog tracks; do "tests/check_$t.sh" "$CROSSDECK"; done
done
