"""An X4 without the reader: runs the app in tests/host.lua and paints what it draws.

    s = Sim()                       touch, like the X4 Pro; Sim(touch=False) for the X4 Classic's buttons
    s.tap_text('ROLL'); s.key('ok'); s.texts(); s.shot('dice.png')

The screen is 480x800 in pure black and white. The letters are Noto Sans, or DejaVu Sans; the
reader's own look a little different, so nothing here may depend on an exact width.
Needs pillow and cairocffi, and .lua/lua32 from tools/get_lua.sh. After the offline harness of
github.com/omer-faruq-xteink/touch-licorice-apps (MIT), which works the same way.
APP=build/crossdeck runs the app as tools/build.py puts it together.
"""
import io, json, math, os, subprocess, tempfile
import cairocffi as cairo
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(HERE)
W, H = 480, 800
SIZES = (17, 20, 26, 46, 68)
FONTS = [os.environ.get('SIM_FONT', ''),
         os.path.join(ROOT, '../dreamwa11/crossdeck/lib/EpdFont/builtinFonts/source/NotoSans/NotoSans-Regular.ttf'),
         '/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf', '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf']


class Sim:
    def __init__(self, touch=True, ttf=True, files=None, font=None, seed=1, app=None, without='', user=None, limit=None):
        self.font = font or next(f for f in FONTS if f and os.path.exists(f))
        self.faces = {px: ImageFont.truetype(self.font, px) for px in SIZES}
        chars = list(range(32, 127)) + list(range(160, 1300))
        fd, self.metrics = tempfile.mkstemp('.lua')
        with os.fdopen(fd, 'w') as f:
            f.write('return {' + ','.join('[%d]={%s}' % (px, ','.join(
                f'[{c}]={round(face.getlength(chr(c)) * 100)}' for c in chars)) for px, face in self.faces.items()) + '}')
        env = {k: v for k, v in os.environ.items() if k not in ('LD_PRELOAD', 'LUA_LIMIT_KB')}
        if limit:                      # KB for the app, on top of what the stand-in itself takes
            env['LUA_LIMIT_KB'] = str(limit + 215)
        self.p = subprocess.Popen(
            [os.path.join(ROOT, '.lua/lua32'), os.path.join(HERE, 'host.lua'), app or os.environ.get('APP') or os.path.join(ROOT, 'app'),
             self.metrics, 'touch' if touch else 'buttons', 'ttf' if ttf else 'system', without],
            stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True, env=env)
        for name, text in (files or {}).items():
            self.put(name, text)
        for name, text in (user or {}).items():
            self.file(name, text)
        self.do(f'seed {seed}')
        self.base = self.state()['kb']
        self.do('start')

    def do(self, line):
        self.p.stdin.write(line + '\n')
        self.p.stdin.flush()
        got = []
        while True:
            l = self.p.stdout.readline()
            if not l:
                raise RuntimeError('the host ended')
            if l == 'ok\n':
                return ''.join(got)
            if l.startswith('error '):
                raise AssertionError(l[6:].strip())
            got.append(l)

    def draw(self):
        ops = json.loads(self.do('draw'))
        for o in ops:
            if o['op'] == 'text' and o['a'][2].startswith('Something went wrong'):
                raise AssertionError('the app shows an error: ' + ' '.join(self._texts(ops)[1:]))
        return ops

    def _words(self, ops):
        """[(words, x, y, px)]; bold is the same words again a pixel over, and counts once"""
        out, last = [], None
        for o in ops:
            if o['op'] != 'text':
                continue
            x, y, t = o['a']
            if last != (t, x - 1, y):
                out.append((t, x, y, o['o']['font']))
            last = (t, x, y)
        return out

    def _texts(self, ops): return [w[0] for w in self._words(ops)]
    def texts(self): return self._texts(self.draw())
    def tap(self, x, y): self.do(f'tap {int(x)} {int(y)}')
    def key(self, k): self.do(f'key {k}')
    def swipe(self, d): self.do(f'swipe {d}')
    def state(self): return json.loads(self.do('state'))
    def get(self, name): return json.loads(self.do(f'get {name}'))
    def put(self, name, text): self.do(f'put {name} {text.encode().hex()}')

    def file(self, name, text):
        """one of the user's own files, in AppFiles/crossdeck"""
        self.do(f"file {name.replace(' ', '%20')} {(text if isinstance(text, bytes) else text.encode()).hex()}")
    def files(self): return json.loads(self.do('files'))
    def type(self, words):
        """answers the reader's keyboard; None leaves it"""
        self.do('type' if words is None else f"type ={words.encode().hex()}")
    def typing(self): return self.do('typing').strip() == '1'

    def tap_text(self, s, nth=0):
        """tap in the middle of the words `s` (the nth of them, or -1 for the last)"""
        spots = [w for w in self._words(self.draw()) if w[0] == s]
        assert spots, f'no "{s}" on the screen, only {self.texts()}'
        _, x, y, px = spots[nth]
        self.tap(x + self.faces[px].getlength(s) / 2, y + px / 2)

    def image(self):
        buf = np.zeros((H, W, 4), np.uint8)
        surf = cairo.ImageSurface(cairo.FORMAT_RGB24, W, H, buf, W * 4)
        c = cairo.Context(surf)
        c.set_line_join(cairo.LINE_JOIN_ROUND)
        c.set_line_cap(cairo.LINE_CAP_ROUND)
        for op in self.draw():
            k, a, o = op['op'], op['a'], op['o']
            lw, fill = o.get('line_width', 1), o.get('fill')
            v = 1 if o.get('color') == 0 else 0
            c.set_source_rgb(v, v, v)
            c.set_line_width(lw)
            if k == 'clear':
                c.set_source_rgb(1, 1, 1)
                c.paint()
            elif k == 'text':
                px = o['font']
                m = Image.new('L', (W, H))
                height = {17: 20, 20: 24, 26: 30}.get(px, px * 5 // 4)
                ImageDraw.Draw(m).text((a[0], a[1] + height * 4 // 5), a[2], font=self.faces[px], fill=255, anchor='ls')
                surf.flush()
                buf[np.asarray(m) > 110] = 0
                surf.mark_dirty()
            elif k == 'rect':
                x, y, w, h = a
                # an outline lies inside its box
                i = 0 if fill else lw / 2
                r = max(0, min(o.get('radius', 0) - i, w / 2 - i, h / 2 - i))
                x, y, w, h = x + i, y + i, w - 2 * i, h - 2 * i
                c.new_path()
                c.arc(x + w - r, y + r, r, -math.pi / 2, 0)
                c.arc(x + w - r, y + h - r, r, 0, math.pi / 2)
                c.arc(x + r, y + h - r, r, math.pi / 2, math.pi)
                c.arc(x + r, y + r, r, math.pi, 1.5 * math.pi)
                c.close_path()
                c.fill() if fill else c.stroke()
            elif k == 'image':
                im = Image.open(io.BytesIO(bytes.fromhex(o['png']))).convert('L')
                if o['rotate'] == 180:
                    im = im.rotate(180)
                surf.flush()
                x, y = a[:2]
                buf[y:y + im.height, x:x + im.width, :3] = np.asarray(im)[:, :, None]
                surf.mark_dirty()
            elif k in ('circle', 'arc'):
                c.new_path()
                t = (0, 360) if k == 'circle' else a[3:5]
                c.arc(a[0] + 0.5, a[1] + 0.5, a[2] - (0 if fill else lw / 2), math.radians(t[0]), math.radians(t[1]))
                c.fill() if fill else c.stroke()
            else:
                c.new_path()
                for i in range(0, len(a), 2):
                    c.line_to(a[i] + 0.5, a[i + 1] + 0.5)
                if k == 'polygon':
                    c.close_path()
                c.fill() if fill else c.stroke()
        surf.flush()
        return Image.fromarray(buf[:, :, 0]).point(lambda p: 255 if p > 127 else 0).convert('1')

    def shot(self, path):
        im = self.image()
        os.makedirs(os.path.dirname(os.path.abspath(path)), exist_ok=True)
        im.save(path)
        return im

    def close(self):
        self.p.kill()
        os.unlink(self.metrics)
