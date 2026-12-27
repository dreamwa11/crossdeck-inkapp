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
    for t in ('CARDS', 'TAROT', 'DICE', 'ORACLE', 'HIT POINTS', 'CLOCKS', 'PROMPTS', 'TURNS', 'MAP CRAWL'):
        assert t in s.texts()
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
    s.key('back')
    use_all(s)
    names = ('dice', 'clocks', 'dicelog', 'menu', 'cards', 'tarot', 'hp', 'turns', 'map', 'prompts', 'oracle', 'mythic')
    names = [n + '.txt' for n in names]
    good = {n: s.get(n) for n in names}
    assert all(good.values()), [n for n in names if not good[n]]
    seen = tour(s)
    s.do('leave')
    s.do('start')
    assert tour(s) == seen, 'every tool is as it was left'
    for _ in range(40):
        for n in names:
            b = list(good[n])
            for _ in range(rnd.randint(1, 4)):
                if rnd.random() < 0.3: b = b[:rnd.randrange(len(b))] or ['x']
                else: b[rnd.randrange(len(b))] = rnd.choice('{}ist0123456789:- ab\n')
            s.put(n, ''.join(b))
        s.do('start')
        tour(s)


TOOLS = ('CARDS', 'TAROT', 'DICE', 'ORACLE', 'HIT POINTS', 'CLOCKS', 'PROMPTS', 'TURNS', 'MAP CRAWL')


def go(s, *taps):
    for t in taps:
        s.tap_text(*t) if isinstance(t, tuple) else s.tap_text(t)


def home(s):
    while 'CROSSDECK' not in s.texts():
        s.key('back')


def tour(s):
    """what every tool shows, opened one after another"""
    out = []
    for t in TOOLS:
        home(s)
        s.tap_text(t)
        out.append(s.texts())
        check(s)
    home(s)
    return out


def use_all(s):
    """leaves something in every tool"""
    home(s)
    go(s, 'CARDS', 'JOKERS OFF', 'DRAW', 'DRAW', 'DRAW'); home(s)
    go(s, 'TAROT', 'THREE', 'DRAW 3', 'DRAW 3'); home(s)
    go(s, 'HIT POINTS', '-5', 'TWO', 'FOE'); s.type('Ogre'); go(s, ('+1', 1)); home(s)
    s.tap_text('TURNS')
    for n in ('Mira', 'Wolf'):
        s.tap_text('+ ADD'); s.type(n); go(s, 'ROLL A d20', 'DONE')
    go(s, 'START'); home(s)
    s.tap_text('MAP CRAWL')
    for x, y in ((240, 480), (300, 540), (240, 420), (180, 540)): s.tap(x, y)
    home(s)
    s.tap_text('PROMPTS'); s.tap(240, 120); s.tap(240, 300); go(s, 'SHUFFLE', 'NEXT', 'NEXT'); home(s)
    go(s, 'ORACLE', 'LIKELY', 'PERSON', 'FANTASY', 'Mythic GME 2e', '50/50', 'SCENE', 'LISTS', 'ADD')
    s.type('Find the bell'); s.key('back')
    go(s, 'MYTHIC', 'My tables', 'Weather on the road'); home(s)


def test_cards():
    s = Sim()
    go(s, 'CARDS', 'DRAW')
    assert '51 LEFT' in s.texts() and any(' OF ' in t for t in s.texts())
    s.key('down')
    assert '50 LEFT' in s.texts() and 'EARLIER' in s.texts(), 'the lower side button draws'
    s.tap_text('JOKERS OFF')
    assert 'DECK OF 54' in s.texts() and '54 LEFT' in s.texts()
    for _ in range(54):
        s.tap_text('DRAW')
        check(s)
        assert s.state()['images'] <= 7
    s.tap_text('EMPTY')
    assert '0 LEFT' in s.texts()
    s.tap_text('SHUFFLE')
    assert 'Shuffled. Tap DRAW.' in s.texts()
    s.key('back')
    assert s.state()['images'] == 0, 'the pictures are let go'
    s.tap_text('TAROT')
    names = set()
    for _ in range(78):
        s.tap_text('DRAW')
        names.add([t for t in s.texts() if ' OF ' in t or 'THE ' in t or len(t) > 5][-1])
        assert s.state()['images'] <= 7
    assert '0 LEFT' in s.texts()
    go(s, 'THREE', 'ALL')
    assert 'MAJOR' in s.texts() and '22 LEFT' in s.texts()
    go(s, 'DRAW 3')
    assert 'PAST' in s.texts() and '19 LEFT' in s.texts()
    go(s, 'MAJOR')
    assert '56 LEFT' in s.texts()


def test_no_pictures():
    """A reader that cannot decode pictures, has no keyboard for apps and no folder."""
    s = Sim(without='image,keyboard,files')
    go(s, 'TAROT', 'DRAW'); check(s); go(s, 'THREE', 'DRAW 3'); check(s); home(s)
    go(s, 'CARDS', 'DRAW', 'DRAW'); check(s); home(s)
    go(s, 'TURNS', '+ ADD')
    assert 'Person 1' in s.texts()
    go(s, 'DONE'); home(s)
    go(s, 'HIT POINTS', 'YOU'); check(s); home(s)
    s.tap_text('PROMPTS')
    assert 'No decks yet.' in s.texts()
    home(s)
    go(s, 'ORACLE', 'FANTASY', 'My tables')
    assert 'No tables yet.' in s.texts()


def test_hp():
    s = Sim()
    go(s, 'HIT POINTS', '-5', '-1', '+1', '+5', '+5')
    assert '25' in s.texts() and '-5  -1  +1  +5  +5' in s.texts()
    go(s, 'START 20')
    assert 'START 21' in s.texts() and 'No changes yet' in s.texts()
    go(s, 'TWO', 'THREE')
    assert s.texts().count('RESET') == 4
    s.tap_text('FOE 2'); s.type('\u00c5ke Sj\u00f6berg the very long')
    assert '\u00c5ke' in s.get('hp.txt') and 'very' not in s.get('hp.txt')
    s.tap_text('YOU'); s.type(None)
    assert 'YOU' in s.texts()
    home(s)
    assert any(t.startswith('YOU 21, FO') for t in s.texts())


def test_turns():
    s = Sim()
    s.tap_text('TURNS')
    for i in range(10):
        s.tap_text('+ ADD'); s.type('' if i % 2 else f'Someone {i}')
        go(s, *(['+'] * i)); s.tap_text('DONE'); check(s)
    assert '+ ADD' not in s.texts() and '10 people' in s.texts() and 'Person 10 goes first' in s.texts()
    s.tap_text('START')
    for i in range(10): s.tap_text('NEXT TURN')
    assert 'ROUND 2' in s.texts()
    s.key('up')
    assert 'ROUND 1' in s.texts(), 'the upper side button goes back'
    go(s, ('Someone 0', -1), 'OUT OF THE FIGHT', 'BACK IN THE FIGHT', 'RENAME'); s.type('Ogre')
    assert s.texts()[0] == 'Ogre'
    go(s, 'REMOVE FROM THE LIST')
    assert 'Ogre' not in s.texts() and 'TURNS' in s.texts()
    go(s, 'RESTART', ('RESTART', -1))
    assert 'READY' in s.texts()
    go(s, 'REMOVE ALL', 'CANCEL')
    assert 'READY' in s.texts()
    go(s, 'REMOVE ALL', 'REMOVE')
    assert 'Add everyone in the fight.' in s.texts()


def test_map():
    s, rnd = Sim(), random.Random(5)
    s.tap_text('MAP CRAWL')
    assert '1 explored' in s.texts() and 'Entrance' in s.texts()
    for _ in range(700):
        s.tap(30 + rnd.randrange(420), 84 + rnd.randrange(480))
    check(s)
    n = int([t for t in s.texts() if t.endswith('explored')][0].split()[0])
    assert n > 8, n
    go(s, 'NEW WILDS', 'CANCEL')
    assert f'{n} explored' in s.texts()
    go(s, 'NEW WILDS', 'START')
    assert '1 explored' in s.texts() and 'Camp' in s.texts()


def test_prompts():
    s = Sim(user={'prompts One.txt': '## Part\n- First\n2. Second\n', 'Both.txt': 'x\n', 'tables T.txt': 'a\nb\n',
                  'prompts Bad.txt': b'caf\xe9 \xff\n\tTab\n' + b'long ' * 900 + b'\n', 'prompts Empty.txt': '# nothing\n'})
    s.tap_text('PROMPTS')
    t = s.texts()
    assert 'One' in t and 'Both' in t and 'Bad' in t and 'T' not in t
    go(s, 'One', 'NEXT')
    assert 'First' in s.texts() and 'Part' in s.texts() and '1 / 2' in s.texts()
    go(s, 'NEXT', 'NEXT')
    assert 'The end' in s.texts()
    go(s, 'START OVER', 'BACK ONE')
    assert '2 prompts' in s.texts()
    s.key('back')
    go(s, 'Bad', 'NEXT')
    assert 'caf? ?' in s.texts(), s.texts()
    go(s, 'NEXT', 'NEXT'); check(s); s.key('back')
    go(s, 'Empty'); check(s); s.key('back')
    s.key('back')
    assert 'Empty' in s.texts()
    s.tap_text('PROMPTS')
    assert s.texts()[0] == 'Empty', 'the deck read last opens first'
    s = Sim()
    s.tap_text('PROMPTS')
    assert s.files() == ['prompts Getting started.txt'] and 'Getting started' in s.texts()


def test_oracle():
    s = Sim()
    s.tap_text('ORACLE')
    for genre, name in (('FANTASY', 'Sci-Fi'), ('SCI-FI', 'Mystery'), ('MYSTERY', 'One Page Solo Engine'), ('ONE PAGE', 'Recluse'), ('RECLUSE', None)):
        t = s.texts()
        assert genre in t
        keys = [k for k in ('SMALL', 'LIKELY', 'EVEN', 'HOW', 'SPARK', 'DETAIL', 'TWIST', 'PERSON', 'PLACE', 'CLUE', 'DANGER', 'CHANCE',
                            'FIGHT', 'SCENE', 'PACING', 'FAILURE', 'EVENT', 'ACTION', 'TOPIC', 'NPC', 'HOOK', 'GENERIC', 'DUNGEON', 'HEX') if k in t]
        assert len(keys) >= {'ONE PAGE': 15, 'RECLUSE': 2}.get(genre, 11), (genre, keys)
        keys = [k for k in keys if not (genre == 'ONE PAGE' and k == 'FIGHT' or genre == 'RECLUSE' and k not in ('LIKELY', 'EVEN'))]
        for k in keys * 3:
            s.tap_text(k, -1); check(s)
        s.tap_text('AGAIN')
        if name: go(s, genre, name)
    s.tap_text('LOG')
    pages = int([t for t in s.texts() if '/' in t][0].split('/')[1])
    assert pages > 3
    for _ in range(pages):
        check(s); s.tap_text('NEXT') if 'NEXT' in s.texts() else s.tap_text('FIRST')
    go(s, 'CLEAR', ('CLEAR', -1))
    assert 'Nothing yet. Ask, or roll on a table.' in s.texts()
    s.key('back')
    # All but one can be turned off, and the one in use moves on.
    s.tap_text('RECLUSE')
    for _ in range(9):
        if 'ON' in s.texts(): s.tap_text('ON')
    assert s.texts().count('ON') == 1 and s.texts().count('OFF') == 6


def test_mythic():
    s = Sim()
    go(s, 'ORACLE', 'FANTASY', 'Mythic GME 2e')
    for _ in range(4): s.tap_text('+')
    assert 'CHAOS 9' in s.texts() and '+' not in s.texts()
    for _ in range(12):
        for k in ('CERTAIN', '50/50', 'IMPOSSIBLE', 'SCENE', 'EVENT', 'AGAIN'):
            s.tap_text(k); check(s)
    s.tap_text('LISTS')
    for i in range(27):
        s.tap_text('ADD'); s.type(f'Thread {i}')
    assert 'All 25 lines are taken.' in s.texts() and 'THREADS 25' in s.texts()
    s.tap_text('CHARACTERS 0')
    s.tap(240, 160); s.type('Tana'); go(s, 'Tana', 'COPY', 'Tana', 'COPY', 'Tana', 'COPY')
    assert any(t.startswith('It is on the list three times') for t in s.texts()); check(s)
    go(s, 'Tana', 'RENAME'); s.type('Bo')
    assert s.texts().count('Bo') == 3
    go(s, 'REMOVE', 'ROLL')
    assert 'CHARACTERS LIST' in s.texts() and 'Bo' in s.texts()
    go(s, 'LISTS', ('CHARACTERS 2',), 'CLEAR', ('CLEAR', -1))
    assert 'CHARACTERS 0' in s.texts() and 'THREADS 25' in s.texts()
    s.key('back')
    for page in range(3):
        s.tap_text('WORDS')
        for _ in range(page): s.tap_text('NEXT')
        check(s); s.tap(100, 140); assert 'MYTHIC' in s.texts(); check(s)
    s.tap_text('LOG')
    assert 'by Tana Pigeon, Word Mill Games, CC BY-NC 4.0' in s.texts(); check(s)


def test_mytables():
    s = Sim(user={'tables Mine.txt': '## Loot\n01-50 Gold. Heavy.\n60-99 Lead\n' + ''.join(f'## T{i}\na\nb\n' for i in range(30)),
                  'tables Huge.txt': 'line\n' * 3000, 'prompts P.txt': 'x\n', 'tables Wide.txt': '## W\n' + 'y' * 230 + '\n\u039a\u03b1\u03b9\u03c1\u03cc\u03c2\n'})
    go(s, 'ORACLE', 'FANTASY')
    assert '32 tables in 2 files' in s.texts(), s.texts()
    s.tap_text('My tables')
    t = s.texts()
    assert '1 file left out, too long: Huge' in t and '1 thing to check in your files' in t and 'Mine' in t
    for _ in range(20):
        s.tap_text('Loot'); check(s)
        s.tap_text('AGAIN')
    s.tap_text('1 thing to check in your files')
    assert 'Mine.txt, Loot' in s.texts()
    s.tap_text('DONE')
    while 'W' not in s.texts(): s.tap_text('>')
    for _ in range(8): s.tap_text('W'); check(s)
    s.tap_text('LOG')
    for _ in range(4): check(s); s.swipe('left')


def test_memory():
    """Everything used one after another in a hard limit, as on the reader."""
    s = Sim(limit=1000, user={'tables Big.txt': '## Weather on the road\n' + 'Some words on a line of a table\n' * 750, 'prompts Big.txt': 'A prompt of some words\n' * 400})
    use_all(s)
    for _ in range(3):
        tour(s)
        go(s, 'ORACLE'); s.tap_text('LOG'); home(s)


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
    s.tap(400, 180); s.tap(400, 180); s.tap(400, 180)
    s.do('hold 0')
    assert 'DICE' in s.texts()
    s.key('back')
    assert 'CROSSDECK' in s.texts(), 'opened once'


def test_buttons():
    """The X4 Classic: every key can be reached and pressed with the arrows and OK."""
    s = Sim(touch=False)
    s.key('right')
    s.key('right')
    s.key('ok')
    assert 'DICE' in s.texts() and 'ROLL' in s.texts()
    s.key('ok')
    assert '?' not in s.texts(), 'the ring starts on ROLL'
    for screen, setup in (('DICE', ()), ('DICE', ('more',)), ('DICE', ('ROLL', 'LOG')),
                          ('CLOCKS', ('+ CLOCK', '+ VOW', '+ TRACK')), ('CLOCKS', ('+ CLOCK', '+ VOW', 'EDIT')),
                          ('CARDS', ('DRAW',)), ('TAROT', ('DRAW',)), ('HIT POINTS', ('TWO', 'THREE')), ('ORACLE', ('LIKELY',)),
                          ('ORACLE', ('LIKELY', 'FANTASY')), ('MAP CRAWL', ())):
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
                    if t in ('more', 'LOG', 'EDIT', 'FANTASY'): s.tap_text(t)
                for k in paths[at] + [d]:
                    s.key(k)
                r = ring()
                if r not in paths:
                    paths[r] = paths[at] + [d]
                    todo.append(r)
            if len(setup) and setup[-1] in ('more', 'LOG', 'FANTASY'):
                s.key('back')
        missed = [k for k in keys if k not in paths]
        assert not missed, (screen, setup, missed)


MESS = {'tables Mess.txt': '## A\n1-3 a\n2-6 b\n9 x\n## \nfoo\n' + '## D\n11-16 x\n21-66 A very long result. ' + 'With words. ' * 20,
        'prompts Mess.txt': b'\xe9\xe9 ' * 40 + b'\n## \xc3\xa5\nOne\n' + b'word ' * 400, 'What.txt': 'one\ntwo\n'}


def test_monkey():
    """Thousands of taps and keys anywhere, on both readers, with and without large fonts, with
    letters a good deal wider than expected, and always in 1000 KB."""
    for seed, kw in enumerate(({}, {'ttf': False}, {'touch': False}, {'font': DEJAVU}, {'touch': False, 'ttf': False, 'font': DEJAVU},
                               {'without': 'image,keyboard', 'font': DEJAVU})):
        s, rnd = Sim(seed=seed + 5, limit=1000, user=MESS, **kw), random.Random(seed)
        inside = 0
        for i in range(MONKEY):
            r = rnd.random()
            if s.typing(): s.type(rnd.choice((None, '', 'Mira', '\u00c5ke \u0394\u03b9', 'w' * 48, 'two words')))
            elif r < 0.8: s.tap(rnd.randrange(W), rnd.randrange(H - (0 if r < 0.72 else 80)))
            elif r < 0.96: s.key(rnd.choice(('up', 'down', 'left', 'right', 'ok')))
            elif r < 0.98: s.swipe(rnd.choice(('left', 'right', 'up', 'down')))
            else: s.key('back')
            st = check(s)
            if st['quit'] or i % 600 == 599:
                s.do('leave')
                s.do('start')
        s.close()


MONKEY = int(os.environ.get('MONKEY', 2500))

if __name__ == '__main__':
    for name, fn in list(globals().items()):
        if name.startswith('test_') and (len(sys.argv) < 2 or name in sys.argv):
            fn()
            print(name[5:] + ': ok', flush=True)
    print(f'busiest screen {worst["commands"]} of 1024 drawing commands; most memory {worst["kb"]} KB of about 1000')
