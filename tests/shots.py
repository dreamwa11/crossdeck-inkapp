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
go(s, 'CLOCKS', '+ CLOCK', '+ SLICE', '+ SLICE', '+ VOW', 'MARK +2', 'MARK +2', ('+ TICK', -1), ('+ TICK', -1), '+ TRACK', ('MARK +1', -1), ('MARK +1', -1),
   ('MARK +1', -1), '+ CLOCK', 'EDIT', ('SIZE 4', -1), ('ALARM', -1), 'DONE', ('+ SLICE', -1), ('+ SLICE', -1), ('+ SLICE', -1))
clocks = s.image()
go(s, 'EDIT'); edit = s.image(); go(s, 'DONE', 'ROLL'); roll = s.image(); s.key('back')
go(s, 'DICE', 'd20', 'd8', 'ROLL', 'ROLL', 'ROLL'); dice = s.image()
go(s, 'TOTAL ON'); off = s.image(); go(s, 'TOTAL OFF', 'more', 'dF', 'dF', 'd66'); more = s.image()
go(s, 'DONE', 'ROLL'); mixed = s.image(); go(s, 'LOG'); log = s.image(); s.key('back'); s.key('back')
menu = s.image()
sheet('dice', [('Menu', menu), ('Dice', dice), ('TOTAL OFF', off), ('More dice', more), ('Mixed kinds', mixed), ('Log', log)])
b = Sim(touch=False, seed=11)
go(b, 'CLOCKS', '+ CLOCK', '+ SLICE', '+ VOW', 'MARK +2')
for k in ('up', 'up', 'up'): b.key(k)
e = Sim(); go(e, 'CLOCKS')
sheet('clocks', [('Clocks, empty', e.image()), ('Clocks and tracks', clocks), ('Edit', edit), ('After a progress roll', roll), ('X4 Classic: arrows move the ring', b.image())])

t = Sim(seed=23)
go(t, 'CARDS', 'JOKERS OFF'); [t.tap_text('DRAW') for _ in range(6)]; cards = t.image(); t.key('back')
go(t, 'TAROT', 'DRAW', 'DRAW'); tarot = t.image(); go(t, 'THREE', 'DRAW 3', 'DRAW 3'); spread = t.image(); t.key('back')
go(t, 'HIT POINTS', '-5', '+1', 'TWO', 'FOE'); t.type('Ogre'); go(t, ('-5', 1)); hp = t.image(); t.key('back')
t.tap_text('TURNS')
for n in ('Ogre', 'Brother Aldo', 'Goblin archer', 'Mira'):
    t.tap_text('+ ADD'); t.type(n); go(t, 'ROLL A d20', 'DONE')
go(t, 'START', 'NEXT TURN', ('Goblin archer', -1), 'OUT OF THE FIGHT', 'DONE'); turns = t.image(); t.key('back')
t.tap_text('MAP CRAWL')
import random
r = random.Random(8)
for _ in range(260): t.tap(30 + r.randrange(420), 84 + r.randrange(480))
crawl = t.image(); t.key('back')
go(t, 'PROMPTS'); t.tap(240, 120); go(t, 'NEXT', 'NEXT', 'NEXT', 'NEXT'); prompts = t.image(); t.key('back'); t.key('back')
sheet('tools', [('Cards', cards), ('Tarot', tarot), ('Past, present, future', spread), ('Hit Points', hp), ('Turns', turns), ('Map Crawl', crawl), ('Prompts', prompts)])
go(t, 'ORACLE', 'SPARK', 'TWIST', 'LIKELY', 'PERSON'); oracle = t.image()
go(t, 'FANTASY'); listing = t.image(); go(t, 'One Page Solo Engine', 'HOOK'); opse = t.image()
go(t, 'ONE PAGE', 'Mythic GME 2e', 'LISTS', 'ADD'); t.type('Find the bell'); t.tap_text('ADD'); t.type('Who paid the ferryman?'); lists = t.image(); t.key('back')
go(t, 'LIKELY', '+', 'SCENE')
while 'Interrupted' not in t.texts(): t.tap_text('SCENE')
mythic = t.image()
go(t, 'MYTHIC', 'My tables', 'Weather on the road'); mine = t.image(); go(t, 'LOG'); olog = t.image()
sheet('oracle', [('Oracle', oracle), ('Which oracle', listing), ('One Page Solo Engine', opse), ('Mythic GME 2e', mythic), ('Its lists', lists), ('My tables', mine), ('Log', olog)])
