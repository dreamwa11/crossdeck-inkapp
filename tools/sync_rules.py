"""Copy the rules and tables from the KOReader plugin into app/core and app/mythic.

  python3 -I tools/sync_rules.py /path/to/crossdeck-koreader          copy
  python3 -I tools/sync_rules.py /path/to/crossdeck-koreader --check  only say whether they match

The files in FILES are never edited here: change them in crossdeck-koreader (or in CrossDeck),
then run this again. The reader runs Lua 5.5 and the plugin LuaJIT (Lua 5.1), so a few lines have
to differ; they are all in PATCHES, and a patch that no longer fits stops the copy. The commit
copied from is written to app/core/SOURCE.txt.
"""
import os, subprocess, sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CORE = ('cards', 'clocks', 'dice', 'dicelog', 'engines', 'hitpoints', 'mapcrawl', 'mytables',
        'mythic', 'oracle', 'oracle_tables', 'prompts', 'turns')
FILES = {f'crossdeck.koplugin/crossdeck/{n}.lua': f'app/core/{n}.lua' for n in CORE}
FILES['crossdeck.koplugin/mythic/mythictext.lua'] = 'app/mythic/mythictext.lua'

# file: [(what the plugin has, what the reader needs, why)]
PATCHES = {
    'dice': [('    table.remove(d.value, slot)\n', '    if d.value[slot] then table.remove(d.value, slot) end\n',
              'before a roll there are no values, and Lua 5.5 stops at a place past the end')],
    'clocks': [('return ticks / 4, ticks == 4', 'return ticks // 4, ticks == 4',
                'in Lua 5.5, 8 / 4 is 2.0 and shows as "2.0 BOXES"')],
    'mytables': [('MyTables.FILE_BYTES / 1024 ..', 'MyTables.FILE_BYTES // 1024 ..',
                  'the same: "64.0 KB"'),
                 ('    for n, line in ipairs(lines) do\n',
                  '    for n, line in ipairs(lines) do\n        if n % 50 == 0 and MyTables.rest then MyTables.rest() end\n',
                  'a long file is a lot for the reader at once: memory.lua clears up on the way'),
                 ('or 10 ^ #d', 'or math.tointeger(10 ^ #d)', 'the same: a table numbered to 00 rolled a "d100.0"')],
    # 4294967296 is not an integer where Lua has 32-bit ones, as on the reader.
    'mapcrawl': [('    return s % 4294967296\n', '    return s\n', 'no unsigned 32-bit numbers'),
                 ('roll(m) % total', 'bit.umod(roll(m), total)', 'the same')],
    'prompts': [('(state % 4294967296) % (i + 1)', 'bit.umod(state, i + 1)', 'no unsigned 32-bit numbers')],
}
HEAD = '-- COPIED from crossdeck-koreader by tools/sync_rules.py: do not edit here.\n'


def convert(name, text):
    for old, new, why in PATCHES.get(name, ()):
        if text.count(old) != 1:
            raise SystemExit(f'{name}.lua: the patch for "{old}" ({why}) no longer fits')
        text = text.replace(old, new)
    if name == 'mapcrawl':   # twice in the file, so not in PATCHES
        text = text.replace('roll(m) % Map.DETAILS', 'bit.umod(roll(m), Map.DETAILS)')
        if text.count('bit.umod(') != 3:
            raise SystemExit('mapcrawl.lua: a new use of roll(m); look at PATCHES')
    # The reader's require takes a package path with dots.
    text = text.replace('require("crossdeck/', 'require("core.').replace('require("mythic/', 'require("mythic.')
    return HEAD + text.replace('require("bit")', 'require("core.bit")')


def main():
    if len(sys.argv) < 2:
        raise SystemExit(__doc__)
    src, check, off = sys.argv[1], '--check' in sys.argv, []
    for a, b in FILES.items():
        name = os.path.basename(a)[:-4]
        text = convert(name, open(os.path.join(src, a), encoding='utf-8').read())
        out = os.path.join(HERE, b)
        old = open(out, encoding='utf-8').read() if os.path.exists(out) else None
        if text != old:
            off.append(b)
            if not check:
                os.makedirs(os.path.dirname(out), exist_ok=True)
                open(out, 'w', encoding='utf-8', newline='\n').write(text)
    lic = open(os.path.join(src, 'crossdeck.koplugin/mythic/LICENSE.md'), encoding='utf-8').read()
    commit = subprocess.run(['git', '-C', src, 'rev-parse', 'HEAD'], capture_output=True, text=True, check=True).stdout.strip()
    if not check:
        lic = lic.replace('the plugin and its release zip, which contain it', 'the app and its package, which contain it')
        open(os.path.join(HERE, 'app/mythic/LICENSE.md'), 'w', encoding='utf-8', newline='\n').write(lic)
        open(os.path.join(HERE, 'app/core/SOURCE.txt'), 'w').write(f'github.com/dreamwa11/crossdeck-koreader {commit}\n')
    print(f'{len(FILES)} files from {commit[:7]}: ' + (', '.join(off) + (' differ' if check else ' written') if off else 'all the same'))
    return 1 if check and off else 0


if __name__ == '__main__':
    sys.exit(main())
