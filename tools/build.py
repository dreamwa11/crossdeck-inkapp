"""Put the app together as the reader takes it: build/crossdeck/.

  python3 tools/build.py

A package holds at most 32 code files, 512 KB of them, so files used in one place only go into the
file that uses them, each as a function that runs when it is first asked for. What several tools use
stays a file of its own, and so does Mythic's text, which has its own licence.
"""
import json, os, re, shutil, sys

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
APP, OUT = os.path.join(HERE, 'app'), os.path.join(HERE, 'build/crossdeck')
MAX_FILES, MAX_CODE, MAX_DATA = 32, 512 * 1024, 1024 * 1024

INSIDE = {          # file: the modules put into it
    'index': ['home', 'tools', 'icons'],
    'about': ['credits'],
    'art': ['artindex'],
    'tools/dice': ['core.dice', 'core.dicelog'],
    'tools/clocks': ['core.clocks'],
    'tools/hp': ['core.hitpoints'],
    'tools/turns': ['core.turns'],
    'tools/map': ['core.mapcrawl', 'mapicons', 'core.bit'],
    'tools/prompts': ['core.prompts', 'core.bit'],
}
SHIM = '''local __own, __got, __host = {{}}, {{}}, require
local function require(name)
  if not __own[name] then return __host(name) end
  if __got[name] == nil then __got[name] = __own[name]() end
  return __got[name]
end
{}
'''


def read(module):
    return open(os.path.join(APP, module.replace('.', '/') + '.lua'), encoding='utf-8').read().rstrip('\n')


def main():
    shutil.rmtree(OUT, ignore_errors=True)
    files = sorted(os.path.relpath(os.path.join(d, f), APP)[:-4].replace(os.sep, '/')
                   for d, _, fs in os.walk(APP) for f in fs if f.endswith('.lua'))
    inside = {m.replace('.', '/') for ms in INSIDE.values() for m in ms}
    out = {}
    for f in files:
        if f in inside:
            continue
        text = read(f)
        if f in INSIDE:
            text = SHIM.format('\n'.join(f"__own['{m}'] = function()\n{read(m)}\nend" for m in INSIDE[f])) + text
        out[f] = text + '\n'
    # Nothing outside may ask for what is now inside another file.
    for f, text in out.items():
        for m in re.findall(r'require\("([^"]+)"\)', text):
            if m.replace('.', '/') not in out and m not in INSIDE.get(f, ()):
                raise SystemExit(f'{f}.lua asks for {m}, which is inside another file: see INSIDE')
    size = sum(len(t.encode()) for t in out.values())
    data = os.listdir(os.path.join(APP, 'data'))
    if len(out) > MAX_FILES or size > MAX_CODE:
        raise SystemExit(f'{len(out)} files, {size} bytes: more than the reader takes')
    for d in data:
        if os.path.getsize(os.path.join(APP, 'data', d)) > MAX_DATA or not re.fullmatch(r'[A-Za-z0-9._-]{5,64}\.txt', d):
            raise SystemExit(f'data/{d}: too large, or not a name the reader takes')
    for f, text in out.items():
        path = os.path.join(OUT, f + '.lua')
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, 'w', encoding='utf-8', newline='\n').write(text)
    shutil.copytree(os.path.join(APP, 'data'), os.path.join(OUT, 'data'))
    for f in ('manifest.json', 'icon.png'):
        shutil.copy(os.path.join(APP, f), OUT)
    json.load(open(os.path.join(OUT, 'manifest.json')))
    print(f'build/crossdeck: {len(out)} of {MAX_FILES} code files, {size // 1024} of {MAX_CODE // 1024} KB; {len(data)} data files')


if __name__ == '__main__':
    main()
