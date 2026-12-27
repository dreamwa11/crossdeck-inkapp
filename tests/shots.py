"""Pictures of the app into docs/screens: python3 tests/shots.py"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sim import Sim, ROOT
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(ROOT, 'docs/screens')


def sheet(name, shots):
    f = ImageFont.truetype(Sim().font, 22)
    im = Image.new('L', (len(shots) * 510 + 30, 880), 214)
    d = ImageDraw.Draw(im)
    for i, (title, s) in enumerate(shots):
        d.text((30 + i * 510, 16), title, font=f, fill=0)
        im.paste(s, (30 + i * 510, 54))
    os.makedirs(OUT, exist_ok=True)
    im.save(os.path.join(OUT, name + '.png'))


def go(s, *taps):
    for t in taps:
        s.tap_text(*t) if isinstance(t, tuple) else s.tap_text(t)
    return s


s = Sim(seed=11)
s.do('all')
go(s, 'CLOCKS', '+ CLOCK', '+ SLICE', '+ SLICE', '+ VOW', 'MARK +2', 'MARK +2', ('+ TICK', -1), ('+ TICK', -1), '+ TRACK', ('MARK +1', -1), ('MARK +1', -1),
   ('MARK +1', -1), '+ CLOCK', 'EDIT', ('SIZE 4', -1), ('ALARM', -1), 'DONE', ('+ SLICE', -1), ('+ SLICE', -1), ('+ SLICE', -1))
clocks = s.image()
go(s, 'EDIT'); edit = s.image(); go(s, 'DONE', 'ROLL'); roll = s.image(); s.key('back')
go(s, 'DICE', 'd20', 'd8', 'ROLL', 'ROLL', 'ROLL'); dice = s.image()
go(s, 'TOTAL ON'); off = s.image(); go(s, 'TOTAL OFF', 'more', 'dF', 'dF', 'd66'); more = s.image()
go(s, 'DONE', 'ROLL'); mixed = s.image(); go(s, 'LOG'); log = s.image(); s.key('back'); s.key('back')
menu = s.image()
sheet('dice', [('Menu (mockup: all nine tools)', menu), ('Dice', dice), ('TOTAL OFF', off), ('More dice', more), ('Mixed kinds', mixed), ('Log', log)])
b = Sim(touch=False, seed=11)
go(b, 'CLOCKS', '+ CLOCK', '+ SLICE', '+ VOW', 'MARK +2')
for k in ('up', 'up', 'up'): b.key(k)
e = Sim(); go(e, 'CLOCKS')
sheet('clocks', [('Clocks, empty', e.image()), ('Clocks and tracks', clocks), ('Edit', edit), ('After a progress roll', roll), ('X4 Classic: arrows move the ring', b.image())])
