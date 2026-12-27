#!/bin/sh
# Stands in for luajit in crossdeck-koreader's tests: Lua 5.5, this app's rules.
HERE=$(cd "$(dirname "$0")" && pwd)
exec "$LUA" "$HERE/run.lua" "$HERE/../app" "$@"
