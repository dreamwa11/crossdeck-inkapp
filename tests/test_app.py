"""The app itself, in tests/sim.py: python3 tests/test_app.py"""
import os, random, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from sim import Sim, W, H

DEJAVU = '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf'
worst = {'commands': 0, 'kb': 0}


def check(s, inside=True):
    """Nothing drawn past the edge, and room left under the reader's limits."""
    for o in s.draw():
        if inside and o['op'] == 'text':
            x, y, t = o['a']
            assert x >= 0 and x + s.faces[o['o']['font']].getlength(t) <= W + 1 and 0 <= y < H, (t, x, y)
        if inside and o['op'] == 'rect':
            x, y, w, h = o['a']
            assert x >= 0 and y >= 0 and x + w <= W and y + h <= H and w > 0 and h > 0, o
    st = s.state()
    worst['commands'] = max(worst['commands'], st['commands'])
    worst['kb'] = max(worst['kb'], st['kb'] - s.base)
    assert st['commands'] < 900, st
    return st


def test_dice():
    s = Sim()
    assert s.texts() == ['CROSSDECK', '20', '6', 'DICE', 'Ready to roll', 'CLOCKS', 'None yet', 'ABOUT AND CREDITS']
    s.tap_text('DICE')
    assert '2d6' in s.texts() and s.texts().count('?') == 2
    s.tap_text('d20')
    s.tap_text('ROLL')
    t = s.texts()
    assert '2d6 + 1d20' in t and '?' not in t
    log = s.get('dicelog.txt').split('\n')
    faces = [int(d.split(':')[1]) for d in log[1].split()]
    assert str(sum(faces)) in t, (faces, t)
    s.tap_text('ROLL')
    assert 'EARLIER' in s.texts() and str(sum(faces)) in s.texts()
    s.tap_text('TOTAL ON')
    assert 'TOTAL OFF' in s.texts() and '2d6' in s.texts() and 'd20' in s.texts()
    s.tap_text('TOTAL OFF')
    # Taking one away, rolled or not; then up to twelve, and none past that.
    s.tap(360, 350)
    assert '2d6' in s.texts() and '1d20' not in s.texts()
    s.tap_text('d20')
    s.tap(360, 350)
    assert '1d20' not in s.texts()
    s.tap_text('d20')
    for _ in range(14):
        s.tap_text('d4')
    assert '9d4 + 2d6 + 1d20' in s.texts()
    s.tap_text('CLEAR')
    assert 'Pick some dice' in s.texts()
    s.tap_text('ROLL')
    assert 'Pick some dice' in s.texts(), 'an empty tray does not roll'
    s.tap_text('more')
    for k in ('d2', 'dF', 'd66', '+10', 'ADD d23'):
        s.tap_text(k)
    assert '1d2 + 1d23 + 1dF + 1d66' in s.texts()
    s.tap_text('DONE')
    s.swipe('left')                                  # as the page button: rolls
    assert '?' not in s.texts()
    s.tap_text('LOG')
    assert 'DICE LOG' in s.texts() and '3' in s.texts()
    s.tap_text('CLEAR')
    s.tap_text('CANCEL')
    assert s.get('dicelog.txt').count('\n') == 4
    s.tap_text('CLEAR')
    s.tap_text('CLEAR', -1)
    assert 'Nothing rolled yet.' in s.texts() and s.get('dicelog.txt') == 'dice 1\n'
    # Back goes up a screen at a time, and leaves from the menu.
    s.key('back')
    s.key('back')
    assert 'CROSSDECK' in s.texts() and not s.state()['quit']
    s.key('back')
    assert s.state()['quit']


def test_page_button():
    s = Sim()
    s.tap_text('DICE')
    s.key('down')
    assert '?' not in s.texts(), 'the lower side button rolls'
    assert s.get('dicelog.txt').count('\n') == 2, 'one press, one roll, though it comes as three events'


def test_clocks():
    s = Sim()
    s.tap_text('CLOCKS')
    s.tap_text('+ CLOCK')
    for _ in range(3):
        s.tap_text('+ SLICE')
    assert '3 OF 4' in s.texts()
    s.tap(60, 150)                                   # the clock itself
    assert 'FULL: IT HAPPENS' in s.texts() and 'FULL' in s.texts()
    s.tap_text('-')
    assert '3 OF 4' in s.texts()
    s.tap_text('+ VOW')
    assert 'ROLL needs a full box' in s.texts()
    s.tap_text('MARK +2')
    assert '2 BOXES' in s.texts() and 'DANGEROUS: 2 BOXES A MARK' in s.texts()
    s.tap_text('ROLL')
    assert any(w in s.texts() for w in ('MISS', 'WEAK HIT', 'STRONG HIT'))
    s.tap_text('+ TRACK')
    s.tap_text('+ TICK', -1)
    assert '0 BOXES, 1 TICK' in s.texts()
    s.tap_text('+ CLOCK')
    assert '+ CLOCK' not in s.texts() and '4 of 4' in s.texts()
    s.tap_text('EDIT')
    s.tap_text('SIZE 4')
    s.tap_text('DANGER')
    assert 'SIZE 6' in s.texts() and s.texts().count('ALARM') >= 2, 'the first is renamed'
    s.tap_text('X', 1)
    assert 'VOW' not in s.texts() and '3 of 4' in s.texts()
    for _ in range(3):
        s.tap_text('X')
    assert 'EDIT' in s.texts() and '+ CLOCK' in s.texts()


def test_kept():
    """What was there is there after leaving, and one bad file spoils nothing."""
    s = Sim()
    s.tap_text('DICE'); s.tap_text('d12'); s.tap_text('more'); s.tap_text('d7'); s.tap_text('+1'); s.tap_text('DONE')
    s.tap_text('ROLL')
    dice = s.texts()
    s.key('back')
    s.tap_text('CLOCKS'); s.tap_text('+ VOW'); s.tap_text('MARK +2'); s.tap_text('EDIT'); s.tap_text('-'); s.tap_text('DONE')
    clocks, menu = s.texts(), None
    assert 'no ROLL under 10' in clocks
    s.key('back')
    menu = s.texts()
    assert 'VOW 2/9' in menu and any(t.startswith('Last roll: ') for t in menu)
    s.do('leave')
    s.do('start')
    assert s.texts() == menu
    s.tap_text('DICE')
    assert s.texts() == dice
    s.tap_text('more')
    assert 'ADD d14' in s.texts()
    s.key('back'); s.key('back'); s.tap_text('CLOCKS')
    assert s.texts() == clocks
    rnd = random.Random(3)
    names = ('dice.txt', 'clocks.txt', 'dicelog.txt', 'menu.txt')
    good = {n: s.get(n) for n in names}
    for _ in range(150):
        for n in names:
            b = list(good[n])
            for _ in range(rnd.randint(1, 4)):
                what = rnd.random()
                if what < 0.3: b = b[:rnd.randrange(len(b))] or ['x']
                else: b[rnd.randrange(len(b))] = rnd.choice('{}ist0123456789:- ab\n')
            s.put(n, ''.join(b))
        s.do('start'); check(s, False)
        s.tap_text('DICE'); check(s, False); s.tap_text('ROLL'); check(s, False)
        s.key('back'); s.tap_text('CLOCKS'); check(s, False); s.tap_text('EDIT'); check(s, False)


def test_card_full():
    s = Sim()
    s.tap_text('CLOCKS')
    s.do('refuse 1')
    s.tap_text('+ CLOCK')
    s.do('refuse 0')
    assert s.get('clocks.txt') == ''
    s.do('leave')
    assert s.get('clocks.txt') != '', 'what the card refused is written on leaving'


def test_early_taps():
    """Taps that come before the reader has redrawn."""
    s = Sim()
    s.draw()
    s.do('hold 1')
    s.tap(120, 180); s.tap(120, 180); s.tap(120, 180)
    s.do('hold 0')
    assert 'DICE' in s.texts()
    s.key('back')
    assert 'CROSSDECK' in s.texts(), 'opened once'


def test_buttons():
    """The X4 Classic: every key can be reached and pressed with the arrows and OK."""
    s = Sim(touch=False)
    s.key('ok')
    assert 'DICE' in s.texts() and 'ROLL' in s.texts()
    s.key('ok')
    assert '?' not in s.texts(), 'the ring starts on ROLL'
    for screen, setup in (('DICE', ()), ('DICE', ('more',)), ('DICE', ('ROLL', 'LOG')),
                          ('CLOCKS', ('+ CLOCK', '+ VOW', '+ TRACK')), ('CLOCKS', ('+ CLOCK', '+ VOW', 'EDIT'))):
        s = Sim(touch=False)
        for t in (screen,) + setup:
            s.tap_text(t)
        ops = s.draw()
        keys = {tuple(o['a']) for o in ops if o['op'] == 'rect' and o['o'].get('line_width') in (2, 4)
                and o['o'].get('radius') == 10}
        def ring():
            r = [o for o in s.draw() if o['op'] == 'rect' and o['o'].get('radius') == 14 and o['o'].get('line_width') == 3]
            assert len(r) == 1, 'one ring'
            x, y, w, h = r[0]['a']
            return (x + 6, y + 6, w - 12, h - 12)
        seen, todo = {ring(): ''}, [ring()]
        paths = {ring(): []}
        back = {'up': 'down', 'down': 'up', 'left': 'right', 'right': 'left'}
        while todo:
            at = todo.pop()
            for d in back:
                # from a fresh start of the screen, walk the path and one step more
                s.key('back')
                s.tap_text(screen)
                for t in setup:
                    if t in ('more', 'LOG', 'EDIT'): s.tap_text(t)
                for k in paths[at] + [d]:
                    s.key(k)
                r = ring()
                if r not in paths:
                    paths[r] = paths[at] + [d]
                    todo.append(r)
            if len(setup) and setup[-1] in ('more', 'LOG'):
                s.key('back')
        missed = [k for k in keys if k not in paths]
        assert not missed, (screen, setup, missed)


def test_monkey():
    """Thousands of taps and keys anywhere, on both readers, with and without large fonts, and with
    letters a good deal wider than expected."""
    for seed, kw in enumerate(({}, {'ttf': False}, {'touch': False}, {'font': DEJAVU}, {'touch': False, 'ttf': False, 'font': DEJAVU})):
        s, rnd = Sim(seed=seed + 5, **kw), random.Random(seed)
        for i in range(1500):
            r = rnd.random()
            if r < 0.8: s.tap(rnd.randrange(W), rnd.randrange(H))
            elif r < 0.97: s.key(rnd.choice(('up', 'down', 'left', 'right', 'ok')))
            elif r < 0.98: s.swipe(rnd.choice(('left', 'right', 'up', 'down')))
            else: s.key('back')
            st = check(s)
            if st['quit'] or i % 400 == 399:
                s.do('leave')
                s.do('start')
        s.close()


if __name__ == '__main__':
    for name, fn in list(globals().items()):
        if name.startswith('test_') and (len(sys.argv) < 2 or name in sys.argv):
            fn()
            print(name[5:] + ': ok', flush=True)
    print(f'busiest screen {worst["commands"]} of 1024 drawing commands; most memory {worst["kb"]} KB of about 1000')
