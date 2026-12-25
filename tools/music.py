"""Plays the music of the road into sound/ride_*.ogg: one piece for the day, one for the night, one for snow, and
the slow one for the way home into sound/home.ogg. Names on the command line pick some of them.

Every piece for the road comes in two parts of equal length, which the game mixes: `low` keeps the time, `high` has the tune.
Tunes are written as note and length, `D5.2`, in the smallest step of the piece; `r` is a rest, `|` a bar line.
All of them end up in the key of the alphorn, so that its calls fit."""
import re
import sys

import numpy as np

from sounds import RATE, alphorn, band, hall, save, shape

rng = np.random.default_rng(1291)
STEPS = {'C': 0, 'D': 2, 'E': 4, 'F': 5, 'G': 7, 'A': 9, 'B': 11}
CHORDS = {'': (0, 4, 7), 'm': (0, 3, 7), '7': (0, 4, 10)}


def pitch(name):
    """The number of a note, 69 for A4."""
    letter, sign, octave = re.fullmatch(r'([A-G])([#b]?)(\d)', name).groups()
    return STEPS[letter] + {'': 0, '#': 1, 'b': -1}[sign] + 12 * (int(octave) + 1)


def hertz(note):
    return 440. * 2 ** ((note - 69) / 12)


# The instruments. All take a frequency, the seconds a note is held, and how hard it is played.

def _partials(f, count, top=12000.):
    return np.arange(1, 1 + max(1, min(count, int(top / f))))


def string(f, held, hard, where=.18, ring=2.6, bright=1.5):
    """A plucked string: its high partials die first."""
    t = np.arange(int(min(held * 1.6 + .5, ring) * RATE)) / RATE
    a = np.zeros(len(t))
    for k in _partials(f, 26):
        level = np.sin(np.pi * k * where) / k ** bright * hard ** (.15 * k)
        fall = ring / (1 + .22 * k + (f * k / 2600) ** 1.2)
        a += level * np.sin(2 * np.pi * f * k * np.sqrt(1 + .00012 * k * k) * t + rng.random() * .4) * np.exp(-5.2 * t / fall)
    thumb = rng.standard_normal(len(t)) * np.exp(-t / .004) * .05
    return (a + thumb) * np.minimum(t / .0015, 1) * np.clip((t[-1] - t) / .12, 0, 1) * hard


def bass(f, held, hard):
    return string(f, held, hard, .29, 1.5, 1.35) * 1.25


def reeds(f, held, hard, beat=2.6):
    """An accordion: two reeds a little apart, and the bellows behind them."""
    t = np.arange(int((held + .10) * RATE)) / RATE
    a = np.zeros(len(t))
    for f_, g in ((f * 2 ** (-beat / 1200), .9), (f * 2 ** (beat * 1.9 / 1200), 1.)):
        turn = rng.random() * 7
        for k in _partials(f_, 22, 7000.):
            a += g * k ** -.95 * np.exp(-((f_ * k) / 3400) ** 2) * (1.25 if k % 2 else .8) * np.sin(2 * np.pi * f_ * k * t + turn * k)
    return a * np.clip(t / .028, 0, 1) ** .8 * np.clip((held + .08 - t) / .07, 0, 1) * (.86 + .14 * np.exp(-t / .12)) * hard * .36


def clarinet(f, held, hard):
    t = np.arange(int((held + .10) * RATE)) / RATE
    wave = f * (1 + .0045 * np.sin(2 * np.pi * 5.1 * t) * np.clip((t - .22) / .3, 0, 1) - .012 * np.exp(-t / .018))
    turn = 2 * np.pi * np.cumsum(wave) / RATE
    env = np.clip(t / .035, 0, 1) ** 1.2 * np.clip((held + .07 - t) / .08, 0, 1) * (.9 + .1 * np.exp(-t / .2))
    a = sum((1 if k % 2 else .10 + .05 * k) * k ** -1.25 * env ** (1 + .10 * k) * np.exp(-((f * k) / 3800) ** 2) * np.sin(turn * k) for k in _partials(f, 14))
    puff = shape(rng.standard_normal(len(t)), band(900, 4200)) * env * .035
    return (a + puff) * hard


def whistle(f, held, hard):
    """A low wooden whistle, mostly breath and one pure tone."""
    t = np.arange(int((held + .16) * RATE)) / RATE
    wave = f * (1 + .007 * np.sin(2 * np.pi * 4.4 * t) * np.clip((t - .3) / .5, 0, 1) - .02 * np.exp(-t / .03))
    turn = 2 * np.pi * np.cumsum(wave) / RATE
    env = np.clip(t / .07, 0, 1) ** 1.3 * np.clip((held + .13 - t) / .14, 0, 1) * (.92 + .08 * np.sin(2 * np.pi * 4.4 * t + 1))
    a = np.sin(turn) + .22 * env * np.sin(2 * turn + .3) + .10 * env * np.sin(3 * turn + 1)
    breath = shape(rng.standard_normal(len(t)), band(f * .9, f * 3.2)) * .11
    return (a + breath) * env * hard


def bells(f, held, hard):
    """A music box: a steel tongue and its comb."""
    t = np.arange(int(1.9 * RATE)) / RATE
    a = sum(g * np.sin(2 * np.pi * f * m * t + rng.random()) * np.exp(-6.9 * t / d) for m, d, g in ((1, 1.9, 1), (2.0, 1.1, .16), (3.93, .5, .22), (6.27, .22, .14), (9.1, .09, .10)) if f * m < 15000)
    return a * np.minimum(t / .0008, 1) * np.clip((1.9 - t) / .2, 0, 1) * hard


def brush(hard, low=2600., high=9000., fall=.045):
    t = np.arange(int(.3 * RATE)) / RATE
    return shape(rng.standard_normal(len(t)), band(low, high)) * np.minimum(t / .006, 1) * np.exp(-t / fall) * hard


def sleigh(hard):
    """A strap of small bells, shaken once."""
    t = np.arange(int(.45 * RATE)) / RATE
    a = np.zeros(len(t))
    for _ in range(22):
        late = rng.uniform(0, .035)
        f = rng.uniform(3300, 9800)
        a += np.sin(2 * np.pi * f * t + rng.random() * 6) * np.exp(-np.maximum(t - late, 0) / rng.uniform(.03, .11)) * (t > late)
    return a * hard * .16


class Part:
    """A loop. What rings beyond its end is heard at its beginning."""

    def __init__(self, seconds):
        self.size = int(round(seconds * RATE))
        self.sound = np.zeros((self.size, 2))

    def add(self, a, at, side=0., level=1.):
        """Puts a sound at a time, a little early or late as people play, and to one side."""
        i = int((at + rng.normal(0, .004)) * RATE)
        where = np.arange(i, i + len(a)) % self.size
        np.add.at(self.sound, where, a[:, None] * level * np.array([1 - side, 1 + side]))

    def room(self, seconds, wet, dark):
        out = hall(self.sound.mean(1), seconds, wet, dark)
        echo = out - np.pad(self.sound.mean(1), (0, len(out) - self.size))[:, None]
        for i in range(0, len(echo), self.size):
            piece = echo[i:i + self.size]
            self.sound[:len(piece)] += piece
        return self.sound


def tune(text):
    """Yields (first step, steps, note or None), and checks that the bars add up."""
    at, bars = 0., [b.split() for b in text.replace('\n', ' ').split('|') if b.strip()]
    size = sum(float(w.split('.', 1)[1]) for w in bars[0])
    for number, bar in enumerate(bars):
        long = 0.
        for word in bar:
            name, steps = word.split('.', 1)
            steps = float(steps)
            yield at + long, steps, None if name == 'r' else pitch(name)
            long += steps
        assert abs(long - size) < 1e-6, f'bar {number + 1} has {long} steps, not {size}: {bar}'
        at += size


def chords(text):
    """Yields the notes of each bar's chord, root first."""
    for name in text.replace('|', ' ').split():
        root, kind = re.fullmatch(r'([A-G][#b]?)(m|7|)', name).groups()
        base = pitch(root + '3')
        yield [base + s for s in CHORDS[kind]]


def near(note, low):
    """The same note in the octave that starts at low."""
    return low + (note - low) % 12


DAY_CHORDS = '''G G C G G Em D7 D7  G G C G D7 D7 G G
C C G G D7 D7 G G7  C C G Em A7 D7 G G
Em Em Am Em B7 B7 Em D7  Em Em Am Em C D7 G D7'''
DAY_TUNE = '''
G4.1 B4.1 D5.2 | E5.1 D5.1 B4.2 | C5.1 E5.1 G5.2 | F#5.1 E5.1 D5.2 | B4.1 D5.1 G5.1.5 F#5.0.5 | E5.1 B4.1 G4.2 | A4.1 C5.1 F#5.1 E5.1 | D5.3 r.1 |
G4.1 B4.1 D5.2 | E5.1 D5.1 B4.2 | C5.1 E5.1 G5.2 | A5.1 G5.1 D5.2 | F#5.1 E5.1 D5.1 C5.1 | A4.1 B4.0.5 A4.0.5 F#4.1 A4.1 | G4.2 B4.1 D5.1 | G4.3 r.1 |
E5.2 C5.1 E5.1 | G5.3 E5.1 | D5.2 B4.1 D5.1 | G5.4 | F#5.1.5 G5.0.5 A5.1 F#5.1 | E5.1 D5.1 C5.1 A4.1 | B4.1 C5.1 D5.1 E5.1 | D5.3 r.1 |
E5.2 C5.1 E5.1 | G5.2 A5.1 G5.1 | B5.2 G5.1 D5.1 | E5.4 | C#5.1 E5.1 A5.1 G5.1 | F#5.1 A5.1 D5.1 F#5.1 | G5.1 D5.1 B4.1 D5.1 | G4.3 r.1 |
E4.1 G4.1 B4.1 E5.1 | D#5.1 E5.1 B4.2 | C5.1 B4.1 A4.1 C5.1 | B4.3 G4.1 | F#4.1 A4.1 B4.1 D#5.1 | F#5.1 E5.1 D#5.1 B4.1 | E5.2 G5.1 E5.1 | D5.3 r.1 |
E4.1 G4.1 B4.1 E5.1 | G5.1 F#5.1 E5.2 | C5.1 E5.1 A5.1 G5.1 | E5.3 G5.1 | E5.1 C5.1 G4.1 C5.1 | D5.1 F#5.1 A5.1 F#5.1 | G5.2 D5.1 B4.1 | A4.1 F#4.1 D4.2'''

NIGHT_CHORDS = '''Dm Dm Gm Dm Bb F A7 A7  Dm Dm Gm C7 F Bb Dm Dm  F C7 Gm Dm Bb Gm A7 A7'''
NIGHT_TUNE = '''
A4.3 | F5.2 E5.1 | D5.2 Bb4.1 | A4.3 | Bb4.1 D5.1 F5.1 | C5.2 A4.1 | C#5.2 E5.1 | A4.2 r.1 |
A4.3 | F5.2 G5.1 | A5.1 Bb5.1 G5.1 | E5.2 C5.1 | F5.2 A4.1 | D5.2 E5.1 | D5.3 | r.3 |
C5.1 F5.1 A5.1 | G5.2 E5.1 | Bb4.1 D5.1 G5.1 | F5.3 | D5.1 F5.1 Bb5.1 | A5.1 G5.1 D5.1 | E5.2 C#5.1 | A4.2 r.1'''

SNOW_CHORDS = '''F F Bb F Gm C7 F C7  F F Bb F Gm C7 F F
Dm Dm A7 Dm Bb F C7 C7  Dm Dm A7 Dm Bb C7 F F
Bb Bb F F Gm C7 F C7'''
SNOW_TUNE = '''
C5.1 F5.1 A5.1 C6.2 A5.1 | Bb5.1 A5.1 G5.1 A5.2 F5.1 | D5.1 F5.1 Bb5.1 D6.2 Bb5.1 | A5.3 C6.3 | G5.1 A5.1 Bb5.1 D6.2 Bb5.1 | C6.1 Bb5.1 G5.1 E5.2 G5.1 | A5.2 G5.1 F5.2 A5.1 | G5.3 C5.3 |
C5.1 F5.1 A5.1 C6.2 A5.1 | Bb5.1 A5.1 G5.1 A5.2 F5.1 | D5.1 F5.1 Bb5.1 D6.2 Bb5.1 | A5.3 F5.3 | G5.1 A5.1 Bb5.1 D6.2 Bb5.1 | C6.1 Bb5.1 G5.1 E5.1 F5.1 G5.1 | F5.2 A5.1 F5.2 C5.1 | F5.5 r.1 |
A5.2 F5.1 D5.2 F5.1 | A5.1 G5.1 F5.1 E5.1 F5.1 D5.1 | E5.2 C#5.1 A4.2 C#5.1 | D5.3 F5.3 | D6.2 Bb5.1 F5.2 Bb5.1 | A5.2 C6.1 A5.2 F5.1 | G5.1 A5.1 Bb5.1 G5.2 E5.1 | C5.5 r.1 |
A5.2 F5.1 D5.2 F5.1 | A5.1 Bb5.1 A5.1 F5.2 D5.1 | C#5.1 E5.1 G5.1 A5.2 G5.1 | F5.3 D5.3 | D5.1 F5.1 Bb5.1 D6.2 C6.1 | Bb5.1 G5.1 E5.1 C5.1 D5.1 E5.1 | F5.2 A5.1 C6.2 A5.1 | F5.5 r.1 |
D6.3 Bb5.3 | F5.1 G5.1 A5.1 Bb5.3 | C6.3 A5.3 | F5.1 G5.1 A5.1 C6.3 | Bb5.2 A5.1 G5.2 D5.1 | E5.2 G5.1 Bb5.2 G5.1 | A5.2 F5.1 C5.2 F5.1 | G5.5 r.1'''


def day():
    """A brisk polka: a plucked bass, an accordion after the beat, a guitar and brushes; a clarinet has the tune."""
    step, shift = 60 / 118 / 2, -1
    bars = list(chords(DAY_CHORDS))
    low, high = (Part(len(bars) * 4 * step) for _ in range(2))
    for n, chord in enumerate(bars):
        at = n * 4 * step
        root = near(chord[0], 36)
        fifth = near(chord[0] + 7, 31)
        low.add(bass(hertz(root + shift), step * 1.7, .95), at, 0, .60)
        low.add(bass(hertz(fifth + shift), step * 1.7, .85), at + 2 * step, 0, .55)
        for beat in (1, 3):
            for k, note in enumerate(chord):
                low.add(reeds(hertz(near(note, 57) + shift), step * .55, .8), at + beat * step, .25, .19)
                low.add(string(hertz(near(note, 52) + shift), step * .8, .8, .12), at + beat * step + k * .007, -.4, .17)
            low.add(brush(.8), at + beat * step, .1, .10)
        low.add(brush(.6, 300, 1600, .05), at, -.1, .10)
        if n % 8 == 7:
            for k in range(3):
                low.add(brush(.5 + .15 * k), at + (2.5 + .5 * k) * step, .1, .10)
    for first, steps, note in tune(DAY_TUNE):
        if note is None:
            continue
        held = steps * step * (.72 if steps <= 1 else .9)
        hard = .8 + .2 * (first % 2 == 0) + rng.normal(0, .03)
        middle = 32 <= first / 4 < 40
        if first / 4 < 32 or middle:
            high.add(clarinet(hertz(note + shift), held, hard), first * step, -.18, .42)
        # The accordion joins in the middle, and takes over for the last lines.
        if first / 4 >= 16:
            high.add(reeds(hertz(note + shift - (12 if middle else 0)), held, hard, 5.5), first * step, .28, .30 if first / 4 < 32 else .42)
    return low.room(.7, .16, 3600), high.room(1.1, .22, 3800)


def night():
    """A slow waltz: a harp over a bass and a far accordion; a wooden whistle has the tune."""
    step, shift = 60 / 96, 1
    bars = list(chords(NIGHT_CHORDS))
    low, high = (Part(len(bars) * 3 * step) for _ in range(2))
    for n, chord in enumerate(bars):
        at = n * 3 * step
        low.add(bass(hertz(near(chord[0], 36) + shift), step * 2.6, .8), at, 0, .62)
        third, fifth = near(chord[1], 50), near(chord[2], 55)
        for k, note in enumerate((near(chord[0], 50), fifth, third + 12, near(chord[0], 62), third + 12, fifth)):
            low.add(string(hertz(note + shift), step * 1.4, .72 + .18 * (k == 0), .3, 2.6, 1.9), at + k * step / 2, -.35 + .12 * k, .34)
        for note in chord:
            low.add(reeds(hertz(near(note, 57) + shift), step * 2.9, .6, 1.6) * np.hanning(int((step * 2.9 + .10) * RATE)) ** .5, at, .2, .10)
    for first, steps, note in tune(NIGHT_TUNE):
        if note is not None:
            high.add(whistle(hertz(note + shift), steps * step * .96, .85 + rng.normal(0, .03)), first * step, -.1, .34)
            if first / 3 >= 8 and steps >= 2:
                high.add(string(hertz(note + shift + 12), step * 2, .5, .3, 2.2, 2.), first * step + .02, .4, .20)
    return low.room(1.8, .30, 2400), high.room(2.6, .42, 2600)


def snow():
    """A ride in a sleigh: small bells on every beat, plucked strings, and a music box with the tune."""
    step, shift = 60 / 104 / 3, 1
    bars = list(chords(SNOW_CHORDS))
    low, high = (Part(len(bars) * 6 * step) for _ in range(2))
    for n, chord in enumerate(bars):
        at = n * 6 * step
        low.add(bass(hertz(near(chord[0], 36) + shift), step * 2, .85), at, 0, .55)
        low.add(bass(hertz(near(chord[0] + 7, 36) + shift), step * 2, .75), at + 3 * step, 0, .48)
        for beat in (2, 5):
            for k, note in enumerate(chord):
                low.add(string(hertz(near(note, 57) + shift), step * .9, .75, .14, 1.4), at + beat * step + k * .006, -.35, .22)
        for beat in range(6):
            low.add(sleigh((1., .35, .55)[beat % 3]), at + beat * step, .3, .20)
    for first, steps, note in tune(SNOW_TUNE):
        if note is not None:
            hard = .8 + .2 * (first % 3 == 0) + rng.normal(0, .03)
            high.add(bells(hertz(note + shift + 12), steps * step, hard), first * step, .2, .26)
            if first / 6 >= 16:
                high.add(clarinet(hertz(note + shift), steps * step * .85, hard * .8), first * step, -.25, .30)
            else:
                high.add(string(hertz(note + shift), steps * step, hard, .1, 1.8), first * step + .004, -.2, .34)
    return low.room(1.2, .20, 4200), high.room(1.8, .28, 4600)


HOME_BAR = 1.56
HOME_INTRO = 2


def home():
    """The tune of the day once more, slowly, as if hummed on the way back: a guitar and a clarinet, then everybody,
    then a music box. It slows down over its last two bars and rests on one chord."""
    global rng
    rng = np.random.default_rng(1848)
    shift = -1
    bars = list(chords(DAY_CHORDS))
    order = ['G G'] + list(range(16)) + list(range(16, 32)) + list(range(8, 16))
    song = list(chords(order[0])) + [bars[i] for i in order[1:]]
    melody = {}
    for first, steps, note in tune(DAY_TUNE):
        melody.setdefault(int(first // 4), []).append((first % 4, steps, note))

    def when(bar, step=0.):
        """Seconds from the start. The last two bars take half as long again."""
        beat = bar + step / 4
        late = max(beat - (len(song) - 2), 0)
        return HOME_BAR * (beat + .25 * late ** 2)

    piece = Part(when(len(song)) + 9)
    for n, chord in enumerate(song):
        part = 0 if n < HOME_INTRO + 8 else 1 if n < HOME_INTRO + 16 else 2 if n < HOME_INTRO + 32 else 3
        step = (when(n, 4) - when(n)) / 4
        notes = [near(chord[0], 43), near(chord[2], 50), near(chord[1], 55), near(chord[0], 60)]
        for k, i in enumerate((0, 1, 2, 3, 2, 1, 2, 1)):
            piece.add(string(hertz(notes[i] + shift), step * 2, .66 + .16 * (k == 0) + rng.normal(0, .02), .24, 2.6, 1.7), when(n, k / 2), -.22, .40)
        if part in (1, 2):
            piece.add(bass(hertz(near(chord[0], 36) + shift), step * 2.4, .75), when(n), 0, .52)
            piece.add(bass(hertz(near(chord[0] + 7, 31) + shift), step * 1.8, .6), when(n, 2), 0, .44)
        if part == 2:
            for beat in (1, 3):
                piece.add(brush(.5), when(n, beat), .15, .07)
        if part in (1, 2):
            for note in chord:
                a = reeds(hertz(near(note, 55) + shift), step * 3.9, .6, 1.6)
                piece.add(a * np.hanning(len(a)) ** .4, when(n), .22, .10 if part == 1 else .13)
    for n, place in enumerate(order[1:], HOME_INTRO):
        step = (when(n, 4) - when(n)) / 4
        for first, steps, note in melody[place]:
            if note is None:
                continue
            held = steps * step * .94
            at, hard = when(n, first), .78 + .12 * (first % 2 == 0) + rng.normal(0, .03)
            if n < HOME_INTRO + 16 or n >= HOME_INTRO + 24 and n < HOME_INTRO + 32:
                piece.add(clarinet(hertz(note + shift), held, hard), at, -.12, .40)
            if HOME_INTRO + 16 <= n < HOME_INTRO + 32:
                piece.add(reeds(hertz(note + shift - 12), held, hard, 4.5), at, .25, .40)
            if n >= HOME_INTRO + 32:
                piece.add(bells(hertz(note + shift + 12), held, hard), at, .25, .22)
                piece.add(whistle(hertz(note + shift), held, hard * .8), at, -.15, .26)
    last = when(len(song))
    for k, note in enumerate((31, 43, 50, 55, 59, 62, 67, 71)):
        piece.add(string(hertz(note + shift), 4., .8, .22, 4.6, 1.7), last + k * .055, -.3 + .08 * k, .42)
    call = alphorn([(4, 1.5), (5, .5), (6, 3.5)], .62)
    piece.add(call / np.abs(call).max(), last + .7, .1, .30)
    sound = piece.room(2.2, .34, 3000)
    return sound * np.clip((len(sound) - np.arange(len(sound))) / (1.5 * RATE), 0, 1)[:, None], when, len(song)


if __name__ == '__main__':
    wanted = sys.argv[1:] or ['day', 'night', 'snow', 'home']
    for name, piece in (('day', day), ('night', night), ('snow', snow)):
        if name not in wanted:
            continue
        low, high = piece()
        # Both parts get the same gain, so their balance is the one written here.
        loud = max(np.abs(low).max(), np.abs(high).max(), np.abs(low + high).max() * .8)
        for part, a in (('low', low), ('high', high)):
            save(f'ride_{name}_{part}', a, .85 * np.abs(a).max() / loud, 3)
    if 'home' in wanted:
        sound, when, bars = home()
        save('home', sound, .85, 4)
        print('sections at', *(f'{when(HOME_INTRO + n):.2f}' for n in (0, 8, 16, 24, 32, 40)))
