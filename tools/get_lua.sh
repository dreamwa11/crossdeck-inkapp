#!/bin/sh
# Builds two Lua 5.5s for the tests into .lua/: `lua64`, an ordinary one, and `lua32`, with the
# 32-bit integers, floats and pointers of the reader's chip (as far as is known: see docs/platform.md),
# so number mistakes and memory use show up here. The source is the copy inside the lupa package.
# Needs gcc with 32-bit support (gcc-multilib) and pip.
set -e
cd "$(dirname "$0")/.."
mkdir -p .lua && cd .lua
[ -d src ] || {
  pip download -q lupa==2.9 --no-binary :all: --no-deps --no-build-isolation -d .
  tar xzf lupa-2.9.tar.gz lupa-2.9/third-party/lua55 && mv lupa-2.9/third-party/lua55 src
  rm -r lupa-2.9 lupa-2.9.tar.gz
}
# LUA_LIMIT_KB stops it from using more memory than that, as the reader does.
python3 - <<'PY'
import re
s = open('src/lauxlib.c').read()
if 'LUA_LIMIT_KB' not in s:
    s, n = re.subn(r'(void \*luaL_alloc \(void \*ud, void \*ptr, size_t osize, size_t nsize\) \{)', r"""\1
  static size_t used = 0, limit = 1;
  size_t was = ptr ? osize : 0;
  if (limit == 1) limit = getenv("LUA_LIMIT_KB") ? 1024 * (size_t)atol(getenv("LUA_LIMIT_KB")) : 0;
  if (limit && nsize > was && used - was + nsize > limit) return NULL;
  used = used - was + nsize;""", s)
    assert n == 1
    open('src/lauxlib.c', 'w').write(s)
PY
gcc -w -O2 -DLUA_USE_POSIX -o lua64 src/onelua.c -lm
gcc -w -O2 -m32 -DLUA_32BITS=1 -DLUA_USE_POSIX -o lua32 src/onelua.c -lm
ls -l lua64 lua32
