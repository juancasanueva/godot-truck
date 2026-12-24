"""Synthesises every sound of the game with numpy, and writes sound/*.ogg through ffmpeg.

Loops are built in the frequency domain, so their ends always meet. Name some sounds to write only those."""
import pathlib
import subprocess
import sys

import numpy as np

RATE = 44100
OUT = pathlib.Path(__file__).resolve().parent.parent / 'sound'
rng = np.random.default_rng(7)


def save(name, a, peak=.85, quality=5):
    if __name__ == '__main__' and sys.argv[1:] and name.rstrip('0123456789') not in sys.argv[1:]:
        return
    a = np.asarray(a, np.float64)
    if a.ndim == 1:
        a = a[:, None]
    a = a - a.mean(0)
    a = a / np.abs(a).max() * peak
    subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(RATE), '-ac', str(a.shape[1]), '-i', '-', '-c:a', 'libvorbis', '-q:a', str(quality), str(OUT / f'{name}.ogg')],
                   input=a.astype(np.float32).tobytes(), check=True)
    print(f'{name:14s} {len(a) / RATE:5.2f} s  rms {np.sqrt((a ** 2).mean()):.3f}')


def shape(a, curve):
    """Filters in a circle: curve maps frequencies to gain."""
    f = np.fft.rfftfreq(len(a), 1 / RATE)
    return np.fft.irfft(np.fft.rfft(a) * curve(f), len(a))


def band(low, high, soft=2.):
    return lambda f: 1 / (1 + (low / np.maximum(f, 1e-3)) ** (2 * soft)) / (1 + (f / high) ** (2 * soft))


def ring(length, modes, attack=.0004):
    """Struck body: modes are (frequency, seconds to fall 60 dB, level)."""
    t = np.arange(int(length * RATE)) / RATE
    a = sum(g * np.sin(2 * np.pi * f * t + rng.random() * .6) * np.exp(-6.9 * t / d) for f, d, g in modes)
    return a * np.minimum(t / attack, 1)


def hall(a, seconds=1.6, wet=.3, dark=3200.):
    """A valley: the sound plus a decaying cloud of echoes, in stereo."""
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    size = len(a) + n
    out = np.zeros((size, 2))
    for c in range(2):
        tail = rng.standard_normal(n) * np.exp(-6.9 * t / seconds) * np.minimum(t / .03, 1)
        tail = shape(tail, band(120, dark, 1))
        tail /= np.sqrt((tail ** 2).sum())
        out[:, c] = np.fft.irfft(np.fft.rfft(a, size) * np.fft.rfft(tail, size), size) * wet
        out[:len(a), c] += a
    return out


def engine(rpm, load, turns=48):
    """Four-cylinder diesel: each firing rings the block and the pipe, and every cylinder differs a little."""
    n = int(round(turns * 2 * 60 / rpm * RATE))
    fire = np.zeros(n)
    knock = np.zeros(n)
    gain = np.array([1., .88, 1.06, .93])
    late = np.array([0, .006, -.004, .003])
    count = turns * 4
    for k in range(count):
        at = (k + late[k % 4] + rng.normal(0, .004)) / count * n
        i = int(at) % n
        fire[i] += gain[k % 4] * (1 + rng.normal(0, .05))
        knock[i] += gain[(k + 1) % 4] * (1 + rng.normal(0, .18))
    f = np.fft.rfftfreq(n, 1 / RATE)
    pipe = np.zeros(len(f), complex)
    for centre, width, level in ((62, 34, 1.), (118, 40, .85), (205, 60, .6), (330, 90, .42 + .3 * load), (540, 150, .22 + .34 * load), (900, 300, .08 + .2 * load)):
        pipe += level / (1 + 1j * (f - centre) / width)
    a = np.fft.irfft(np.fft.rfft(fire) * pipe, n)
    clatter = np.zeros(len(f), complex)
    for centre, width, level in ((1150, 160, .5), (1900, 220, .7), (2750, 300, .6), (3900, 500, .3)):
        clatter += level / (1 + 1j * (f - centre) / width)
    burst = rng.standard_normal(int(.004 * RATE)) * np.exp(-np.arange(int(.004 * RATE)) / (.0009 * RATE))
    c = np.fft.irfft(np.fft.rfft(knock) * clatter * np.fft.rfft(burst, n), n)
    breath = shape(rng.standard_normal(n), band(180, 1500, 1))
    # Air rushes in time with the strokes.
    beat = .6 + .4 * np.cos(2 * np.pi * np.arange(n) * count / n)
    a = a / a.std() + c / c.std() * (.30 - .1 * load) + breath / breath.std() * beat * (.10 + .20 * load)
    return np.tanh(a * (.45 + .35 * load))


def grains(seconds, rate, low, high, sharp, length=.03):
    """Many small crunches at random moments, wrapped round."""
    n = int(seconds * RATE)
    a = np.zeros(n)
    m = int(length * RATE)
    fall = np.exp(-np.arange(m) / (m * .16))
    for _ in range(int(seconds * rate)):
        i = rng.integers(n)
        g = rng.standard_normal(m) * fall * rng.random() ** sharp
        a[(i + np.arange(m)) % n] += g
    return shape(a, band(low, high, 1.5))


def air(seconds, low, high, gusts, depth):
    n = int(seconds * RATE)
    t = np.arange(n) / n
    swell = sum(np.sin(2 * np.pi * (k * t + rng.random())) / k ** .5 for k in range(1, gusts + 1))
    swell = np.clip(.55 + depth * swell / np.abs(swell).max(), .05, 2)
    dull, bright = shape(rng.standard_normal(n), band(low, high, 1)), shape(rng.standard_normal(n), band(high * .7, high * 3, 1))
    return dull / dull.std() * swell + bright / bright.std() * swell ** 3 * .35


def bell(pitch, seconds=1.8):
    modes = [(pitch * k, seconds * d, g) for k, d, g in ((1, 1, 1), (1.52, .7, .7), (2.34, .5, .6), (3.1, .35, .4), (4.2, .24, .35), (5.7, .16, .2), (7.4, .1, .15))]
    return ring(seconds, modes)


def chirp(kind):
    """A small bird: quick sweeps of a pure tone."""
    out = []
    if kind == 0:
        for k in range(rng.integers(4, 8)):
            t = np.arange(int(.075 * RATE)) / RATE
            f = 4300 + 900 * np.sin(2 * np.pi * (t * 14 + .1)) - 90 * k
            out += [np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.sin(np.pi * t / t[-1]) ** 2, np.zeros(int(.035 * RATE))]
    elif kind == 1:
        for f0, f1, d in ((3100, 3600, .16), (3500, 2700, .22)):
            t = np.arange(int(d * RATE)) / RATE
            out += [np.sin(2 * np.pi * np.cumsum(f0 + (f1 - f0) * t / d) / RATE) * np.sin(np.pi * t / d) ** 1.5, np.zeros(int(.05 * RATE))]
    else:
        for k in range(12):
            t = np.arange(int(.03 * RATE)) / RATE
            out += [np.sin(2 * np.pi * np.cumsum(5200 - 1500 * t / t[-1] - 40 * k) / RATE) * np.sin(np.pi * t / t[-1]) ** 2, np.zeros(int(.022 * RATE))]
    return np.concatenate(out)


def owl():
    """A tawny owl: one long note, a pause, and a trembling answer."""
    out = []
    for seconds, tremble, rest in ((.75, 0, 1.5), (.18, 0, .28), (1.5, 1, .1)):
        t = np.arange(int(seconds * RATE)) / RATE
        f = 415 + 28 * np.sin(np.pi * t / seconds)
        tone = np.sin(2 * np.pi * np.cumsum(f) / RATE) + .12 * np.sin(4 * np.pi * np.cumsum(f) / RATE)
        out += [tone * np.sin(np.pi * t / seconds) ** .8 * (1 - .45 * tremble * (.5 + .5 * np.sin(2 * np.pi * 9 * t))), np.zeros(int(rest * RATE))]
    return np.concatenate(out)


def bleat(pitch, seconds, tremble, scared=0.):
    """A goat: a buzzing voice shaped by its mouth, that shakes about ten times a second."""
    t = np.arange(int(seconds * RATE)) / RATE
    u = t / seconds
    shake = np.sin(2 * np.pi * np.cumsum(tremble * (1 + .12 * np.sin(2 * np.pi * 1.3 * t)) * np.ones(len(t))) / RATE)
    f = pitch * (1 + .10 * np.sin(np.pi * u ** .7) - .13 * u + scared * .22 * u * (1 - u) * 4) * (1 + .035 * shake * np.minimum(u * 6, 1))
    phase = np.cumsum(f) / RATE
    # A pulse that closes sharply, once per vibration of the voice.
    saw = phase % 1.
    voice = np.where(saw < .62, np.sin(np.pi * saw / .62) ** 2, 0.) - .35 * np.where(saw >= .62, np.exp(-(saw - .62) * 16), 0.)
    voice = np.diff(voice, prepend=0.) * 6 + rng.standard_normal(len(t)) * (.05 + .07 * scared)
    # The mouth opens from "m" to "eh".
    closed = sum(g * shape(voice, band(c * .80, c * 1.25, 2)) for c, g in ((330, 1.), (1100, .12)))
    opened = sum(g * shape(voice, band(c * .86, c * 1.16, 2)) for c, g in ((690, 1.), (1750, .85), (2650, .5), (3700, .22)))
    mouth = np.clip((u - .05) / .14, 0, 1)
    out = closed / np.abs(closed).max() * (1 - mouth) * .5 + opened / np.abs(opened).max() * mouth
    env = np.clip(t / .035, 0, 1) * np.clip((seconds - t) / (.30 * seconds), 0, 1) ** 1.3
    return out * env * (1 - .42 * (.5 + .5 * shake) * np.minimum(u * 5, 1))


def crack():
    """A crate of eggs giving way: many small shells, a wet slap and the wood under it."""
    n = int(.75 * RATE)
    out = np.zeros(n)
    for k in range(26):
        at = int((rng.random() ** 2.2 * .26 + .002) * RATE)
        f = rng.uniform(1500, 5200)
        tick = knock(.05, [(f, .010, 1.), (f * 1.62, .006, .7)], 1.3, 1200, 9000, .0022) * rng.uniform(.25, 1.)
        out[at:at + len(tick)] += tick[:n - at]
    for at, level in ((.03, .8), (.10, .5), (.19, .35)):
        t = np.arange(int(.16 * RATE)) / RATE
        slap = shape(rng.standard_normal(len(t)), band(220, 1300, 1)) * np.sin(np.pi * np.minimum(t / .05, 1)) * np.exp(-t / .045)
        i = int(at * RATE)
        out[i:i + len(t)] += slap / np.abs(slap).max() * level * 1.5
    thud = knock(.3, [(150, .11, 1), (320, .08, .5)], .4, 150, 1800, .01)
    out[:len(thud)] += thud * .9
    return out


def scatter(bed, sound, at, level, side):
    n = len(bed)
    i = (int(at * n) + np.arange(len(sound))) % n
    pair = sound if sound.ndim == 2 else sound[:, None] * [1, 1]
    bed[i] += pair * level * np.array([min(1, 1 - side), min(1, 1 + side)])


def ambience(kind):
    seconds = 16.
    wind = {'pasture': (140, 620, 5, .4), 'forest': (220, 1100, 4, .5), 'scree': (90, 420, 6, .75), 'night': (110, 480, 4, .35), 'winter': (120, 560, 7, .9)}[kind]
    a, b = air(seconds, *wind), air(seconds, *wind)
    bed = np.stack([a + .5 * b, b + .5 * a], 1)
    bed = bed / bed.std() * .05
    if kind == 'pasture':
        for k in range(17):
            pitch = rng.choice([402., 478., 536., 611.])
            scatter(bed, hall(bell(pitch * (1 + rng.normal(0, .002))), 1.2, .5, 2200), rng.random(), .016 + .022 * rng.random(), rng.uniform(-.8, .8))
        for k in range(5):
            scatter(bed, hall(chirp(rng.integers(3)), .8, .35, 6000), rng.random(), .03, rng.uniform(-.9, .9))
        # Crickets hum in the grass.
        t = np.arange(len(bed)) / RATE
        hum = np.sin(2 * np.pi * 4312 * t) * np.clip(np.sin(2 * np.pi * 22 * t), 0, 1) ** 2 * (.5 + .5 * np.sin(2 * np.pi * t / 2))
        bed += hum[:, None] * [.0035, .0055]
    elif kind == 'forest':
        for k in range(11):
            scatter(bed, hall(chirp(rng.integers(3)), 1.8, .8, 5000), rng.random(), .02 + .045 * rng.random(), rng.uniform(-.9, .9))
    elif kind == 'night':
        for at, side in ((.12, -.6), (.58, .5)):
            scatter(bed, hall(owl(), 2.6, 1.1, 1800), at, .05, side)
        # Two choirs of crickets, a little out of step with each other.
        t = np.arange(len(bed)) / RATE
        for f, beat, swell, side in ((4312, 22, 2, -.4), (3875, 17, 3.2, .5)):
            hum = np.sin(2 * np.pi * f * t) * np.clip(np.sin(2 * np.pi * beat * t), 0, 1) ** 2 * (.55 + .45 * np.sin(2 * np.pi * t * round(16 / swell) / 16))
            bed += hum[:, None] * .010 * np.array([1 - side, 1 + side])
    elif kind == 'winter':
        # Wind that whistles over the snow as it rises.
        t = np.arange(len(bed)) / len(bed)
        for f, k, side in ((410, 2, -.3), (655, 3, .4)):
            gust = np.clip(np.sin(2 * np.pi * (k * t + rng.random())), 0, 1) ** 2
            whistle = shape(rng.standard_normal(len(bed)), band(f * .94, f * 1.06, 6))
            bed += (whistle / whistle.std() * gust)[:, None] * .016 * np.array([1 - side, 1 + side])
        scatter(bed, hall(bell(377.), 2.6, 1.2, 1300), .7, .005, .5)
    else:
        for k in range(3):
            scatter(bed, hall(bell(377.), 2.6, 1.2, 1600), rng.random(), .008, rng.uniform(-.8, .8))
    return bed


def alphorn(notes, beat, root=46.25):
    """Notes are (harmonic, beats). Only the horn's natural tones exist."""
    total = int((sum(b for _, b in notes) * beat + .6) * RATE)
    out = np.zeros(total)
    at = 0.
    for h, beats in notes:
        d = beats * beat
        if h:
            t = np.arange(int((d + .12) * RATE)) / RATE
            f = root * h * (1 + .004 * np.sin(2 * np.pi * 4.6 * t) * np.clip(t - .35, 0, .5) - .03 * np.exp(-t / .025))
            phase = 2 * np.pi * np.cumsum(f) / RATE
            env = np.clip(t / .07, 0, 1) ** 1.4 * np.clip((d + .1 - t) / .14, 0, 1) * (.8 + .2 * np.exp(-t / .5))
            tone = sum(np.sin(phase * k + k) * env ** (1 + .28 * k) * np.exp(-((root * h * k - 330) / 520) ** 2) for k in range(1, 9))
            puff = rng.standard_normal(len(t))
            puff = np.convolve(puff, np.ones(24) / 24, 'same') * env * .10
            i = int(at * RATE)
            out[i:i + len(t)] += (tone + puff)[:total - i]
        at += d
    return out


def knock(seconds, modes, noise, low, high, fall):
    t = np.arange(int(seconds * RATE)) / RATE
    hit = shape(rng.standard_normal(len(t)), band(low, high, 1)) * np.exp(-t / fall)
    return ring(seconds, modes) + hit / np.abs(hit).max() * noise


def moo(pitch, seconds):
    """A cow: a deep voice through a closed mouth, which then opens and closes again."""
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    u = t / seconds
    rough = shape(rng.standard_normal(n), band(3, 28))
    f = pitch * (.72 + .42 * np.sin(np.pi * np.clip(u * 1.08, 0, 1)) ** .8 - .16 * u) * (1 + .010 * rough / rough.std())
    turn = 2 * np.pi * np.cumsum(f) / RATE
    wide = np.clip((u - .16) / .22, 0, 1) * np.clip((.93 - u) / .25, 0, 1)
    out = np.zeros(n)
    for k in range(1, 30):
        h = f * k
        shut = np.exp(-(h / 260) ** 1.4)
        ajar = np.exp(-((h - 430) / 190) ** 2) + .60 * np.exp(-((h - 860) / 210) ** 2) + .16 * np.exp(-((h - 2300) / 420) ** 2) + .25 * np.exp(-(h / 220) ** 2)
        out += (shut * (1 - wide) * .55 + ajar * wide) * np.sin(turn * k + k * k * .7) * k ** -.25
    breath = shape(rng.standard_normal(n), band(300, 1500)) * wide * .22
    return (out + breath) * np.clip(t / .12, 0, 1) * np.clip((seconds - t) / .30, 0, 1) * (1 + .12 * rough / rough.std())


def flutter(birds):
    """A flock taking off: many soft wings, each beating a little faster than the last, and a few calls."""
    n = int(2.2 * RATE)
    out = np.zeros((n, 2))
    for k in range(birds):
        t = np.arange(n) / RATE - abs(rng.normal(0, .20))
        beat = rng.uniform(7.5, 11.) * (1 - .10 * np.clip(t, 0, 2))
        wing = np.clip(np.sin(2 * np.pi * np.cumsum(beat) / RATE + rng.random() * 6), 0, 1) ** 3
        side = rng.uniform(-.7, .7)
        one = shape(rng.standard_normal(n), band(rng.uniform(350, 700), rng.uniform(1800, 3600))) * wing * (t > 0) * np.exp(-np.maximum(t, 0) / .55)
        out += one[:, None] * [1 - side, 1 + side]
    for k in range(4):
        t = np.arange(int(.16 * RATE)) / RATE
        f = rng.uniform(2100, 2900) * (1 + .35 * np.sin(np.pi * t / .16)) * (1 + .06 * np.sin(2 * np.pi * 70 * t))
        call = np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.sin(np.pi * t / .16) ** 2
        i = int(rng.uniform(.05, 1.3) * RATE)
        side = rng.uniform(-.7, .7)
        out[i:i + len(t)] += call[:, None] * [1 - side, 1 + side] * out.std() * 1.3
    return out


def horn(notes, seconds):
    """The two trumpets on the roof of an old truck, not quite in tune."""
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    out = np.zeros(n)
    for f in notes:
        turn = 2 * np.pi * np.cumsum(f * (1 - .035 * np.exp(-t / .03) + .0025 * np.sin(2 * np.pi * 31 * t))) / RATE
        for k in range(1, 26):
            out += np.sin(turn * k + k) * k ** -.45 * np.exp(-((f * k - 1050) / 1250) ** 2) * np.clip(t / (.010 + .0025 * k), 0, 1)
    return out * np.clip((seconds - t) / .06, 0, 1)


def bubbles(seconds, many, low, high):
    """Air that closes in under water: every bubble is a tone that rises as it nears the surface."""
    n = int(seconds * RATE)
    out = np.zeros((n, 2))
    for _ in range(many):
        t = np.arange(int(rng.uniform(.03, .11) * RATE)) / RATE
        f = low * (high / low) ** (rng.random() ** 1.6)
        one = np.sin(2 * np.pi * np.cumsum(f * (1 + rng.uniform(.5, 2.4) * t / .1 * .35)) / RATE) * np.exp(-t * rng.uniform(35, 90)) * np.minimum(t / .002, 1) * (low / f) ** .35 * rng.uniform(.3, 1.)
        i, side = rng.integers(n), rng.uniform(-.6, .6)
        out[(i + np.arange(len(t))) % n] += one[:, None] * [1 - side, 1 + side]
    return out


def slosh(seconds, pitch):
    """A wave that runs up the wall of a big vat, falls back and leaves bubbles."""
    n = int(seconds * RATE)
    t = np.arange(n) / RATE
    rush = shape(rng.standard_normal(n), band(140 * pitch, 900 * pitch, 1.)) * (t / .12) ** 1.5 * np.exp(-1.5 * (t / .12 - 1) * (t > .12)) * np.where(t < .12, 1, 1)
    hiss = shape(rng.standard_normal(n), band(1100, 4200, 1.)) * np.clip((t - .08) / .1, 0, 1) * np.exp(-t / .22)
    body = ring(seconds, [(88 * pitch, .45, 1.), (141 * pitch, .30, .5)], .05)
    air_ = bubbles(seconds, 34, 260 * pitch, 1500 * pitch) * (np.clip((t - .1) / .15, 0, 1) * np.exp(-t / .5))[:, None]
    out = rush / np.abs(rush).max() + .30 * hiss / np.abs(hiss).max() + .22 * body / np.abs(body).max()
    return (out * np.clip((seconds - t) / .15, 0, 1))[:, None] * [1., .92] + air_ / np.abs(air_).max() * .7


OUT.mkdir(exist_ok=True)
if __name__ == '__main__':
    save('engine_idle', engine(760, .1, 24), .7)
    save('engine_mid', engine(1500, .45), .7)
    save('engine_high', engine(2600, .9, 64), .7)
    save('gravel', grains(3., 2600, 500, 5200, 4) + .8 * grains(3., 260, 160, 1400, 2, .06), .6)
    save('planks', np.concatenate([knock(.105 * (1 + rng.normal(0, .001)), [(118 * w, .12, 1), (243 * w, .08, .6), (410 * w, .05, .4)], .5, 200, 2400, .012) for w in 1 + rng.normal(0, .07, 20)]), .6)
    save('rush', air(5., 300, 1500, 3, .3), .5)
    for k in range(3):
        w = 1 + (k - 1) * .09
        save(f'cheese{k}', knock(.5, [(74 * w, .20, 1.), (131 * w, .14, .6), (215 * w, .08, .3)], .35, 90, 900, .016), .8)
        save(f'churn{k}', knock(1.3, [(f * w, d, g) for f, d, g in ((412, .7, .7), (663, .9, .6), (1040, .75, .55), (1587, .6, .5), (2310, .4, .35), (3270, .28, .25), (4700, .16, .15))], .6, 800, 7000, .006), .7)
        save(f'wood{k}', knock(.4, [(163 * w, .13, 1), (322 * w, .10, .7), (540 * w, .06, .5), (905 * w, .04, .3)], .5, 250, 3500, .008), .7)
    save('landing', knock(.9, [(48, .35, 1.), (83, .22, .7), (147, .12, .4), (610, .22, .10), (940, .16, .07)], .55, 60, 2600, .045), .9)
    save('click', knock(.12, [(820, .03, 1), (1430, .02, .6)], .4, 700, 5000, .003), .5)
    save('bell', hall(bell(536., 2.2), 1.2, .3), .6)
    save('delivered', hall(np.concatenate([alphorn([(6, .5), (8, .5), (10, 1), (8, .5), (10, .5), (12, 1.5), (0, .25), (11, .5), (10, .5), (9, .75), (8, 2)], .36), np.zeros(RATE // 2)]), 2.6, .55, 1800), .75)
    save('lost', hall(alphorn([(8, .75), (6, .75), (5, .5), (4, 2.2)], .42), 2.4, .55, 1500), .7)
    save('call', np.roll(hall(np.concatenate([np.zeros(RATE), alphorn([(6, 1), (8, 1.5), (9, .5), (10, 2), (0, 1), (10, .5), (11, .5), (10, .5), (9, .5), (8, 1.5), (6, 2.5)], .62), np.zeros(6 * RATE)]), 4., .9, 1500), 0), .5)
    for kind in ('pasture', 'forest', 'scree', 'night', 'winter'):
        save('air_' + kind, ambience(kind), .6, 4)
    for k, (pitch, seconds) in enumerate(((285, .95), (335, .70), (240, 1.15))):
        save(f'bleat{k}', hall(bleat(pitch, seconds, 9.5 + k), .7, .12, 3000), .75)
    for k, pitch in enumerate((410, 470)):
        save(f'shriek{k}', hall(bleat(pitch, .85, 12.5 + k, 1.), .8, .14, 3400), .8)
    for k in range(3):
        save(f'crack{k}', crack(), .85)
        # A small bell on a goat's neck, struck lightly two or three times.
        ding = np.zeros(int(1.4 * RATE))
        for at in np.cumsum(rng.uniform(.07, .19, 2 + k % 2)) - .07:
            one = bell((905., 1016., 1140.)[k], .9) * rng.uniform(.4, 1.)
            i = int(at * RATE)
            ding[i:i + len(one)] += one[:len(ding) - i]
        save(f'tinkle{k}', ding, .6)
    for k, (pitch_, seconds) in enumerate(((146, 1.9), (128, 2.3), (160, 1.5))):
        save(f'moo{k}', hall(moo(pitch_, seconds), 1.4, .30, 1800), .8)
    save('horn', hall(horn((233., 294.), .62), 2.2, .42, 2600), .8)
    for k in range(3):
        # A broad bell of beaten sheet metal: short, hollow and a little flat.
        save(f'clank{k}', knock(.8, [(f * (1 + .012 * (k - 1)), d, g) for f, d, g in ((318, .50, 1.), (497, .34, .65), (781, .26, .5), (1176, .17, .32), (1730, .10, .22), (2630, .06, .12))], .35, 500, 5200, .005), .7)
    for k in range(2):
        save(f'flutter{k}', flutter(9 + 4 * k), .7)
    # Rain on leaves far away, on the road, and single drops on the roof of the cab.
    far = shape(rng.standard_normal((n := 12 * RATE)), band(700, 9000, .7)) * .5
    drops = np.zeros((n, 2))
    for k in range(1500):
        f = rng.uniform(900, 5200)
        t = np.arange(int(.03 * RATE)) / RATE
        one = (np.sin(2 * np.pi * f * t) * .7 + rng.standard_normal(len(t)) * .5) * np.exp(-t / rng.uniform(.002, .006)) * rng.random() ** 3
        i = rng.integers(0, n - len(t))
        side = rng.uniform(-.8, .8)
        drops[i:i + len(t)] += one[:, None] * [1 - side, 1 + side]
    save('rain', far[:, None] * .16 + np.roll(far, 7001)[:, None] * [.06, -.06] + drops * .55, .6, 4)
    # Wheels in mud: a slow suck and slap.
    save('mud', grains(4., 420, 140, 900, 3, .05) + .5 * grains(4., 1500, 300, 2600, 3), .6)
    # A gust over a gorge: a deep push of air with a whistle in the ropes of the bridge.
    n = 9 * RATE
    push = shape(rng.standard_normal(n), band(70, 520, .8))
    t = np.arange(n) / n
    whistle = sum(shape(rng.standard_normal(n), band(f * .985, f * 1.015, 3.)) * (.5 + .5 * np.sin(2 * np.pi * (k + 2) * t + k)) * a
                  for k, (f, a) in enumerate(((610, 1.), (905, .7), (1370, .35))))
    hiss = shape(rng.standard_normal(n), band(1800, 7000, .8)) * (.6 + .4 * np.sin(2 * np.pi * 5 * t))
    one = push / np.abs(push).max() + .30 * whistle / np.abs(whistle).max() + .16 * hiss / np.abs(hiss).max()
    save('gale', one[:, None] * .8 + np.roll(one, 9001)[:, None] * [.35, -.35], .75)
    # The bell in the church tower: a deep hum under the stroke, and the valley answering.
    strike = 262.
    modes = [(strike * k, d, g) for k, d, g in ((.5, 5.2, .55), (1., 3.6, .8), (1.19, 3., .75), (1.5, 2.2, .35), (2., 2.6, 1.), (2.52, 1.4, .35), (2.99, 1.2, .4), (4.02, .7, .3), (5.4, .4, .2), (7.1, .2, .12))]
    save('toll', hall(ring(5., modes, .002), 2.4, .5, 2600), .7)
    # A dozen people clapping, each at a pace of their own, and tiring after a while.
    n = int(4.6 * RATE)
    clap = np.zeros((n, 2))
    for k in range(14):
        pace, side, low = rng.uniform(3.6, 5.2), rng.uniform(-.8, .8), rng.uniform(700, 1500)
        at, stop = rng.uniform(0, .5), rng.uniform(3., 4.3)
        while at < stop:
            m = int(.05 * RATE)
            one = rng.standard_normal(m) * np.exp(-np.arange(m) / (RATE * rng.uniform(.003, .006)))
            one = shape(one, band(low, low * 3.2, 1.4))
            i = int(at * RATE)
            clap[i:i + m] += (one / np.abs(one).max() * rng.uniform(.5, 1.) * min(1., (stop - at) * 1.5))[:, None] * [1 - side * .6, 1 + side * .6]
            at += 1 / pace + rng.normal(0, .012)
    save('applause', clap, .7)
    for k in range(3):
        w = 1 + (k - 1) * .08
        # Five metres of trunk that drops on the others: a dull, long knock.
        save(f'log{k}', knock(.75, [(61 * w, .34, 1.), (127 * w, .26, .8), (214 * w, .20, .55), (352 * w, .13, .4), (588 * w, .08, .25), (930 * w, .05, .15)], .5, 120, 2100, .014), .85)
        save(f'slosh{k}', slosh(1.1 + .15 * k, 1.12 - .12 * k), .75)
    for k in range(2):
        # A wheel throws a puddle aside: a hard rush of water that patters down.
        s = 1.0 + .2 * k
        t = np.arange(int(s * RATE)) / RATE
        burst = shape(rng.standard_normal(len(t)), band(260, 5200, .9)) * np.clip(t / .025, 0, 1) * np.exp(-t / (.16 + .04 * k))
        patter = (grains(s, 900, 900, 5200, 5) * np.clip((t - .10) / .15, 0, 1) * np.exp(-t / .28))[:, None]
        save(f'puddle{k}', burst[:, None] / np.abs(burst).max() * [1., .9] + .45 * patter / np.abs(patter).max() + .25 * bubbles(s, 30, 240, 1300) * np.exp(-t / .3)[:, None], .8)
    # A sheet of milk that falls on boards.
    n = 4 * RATE
    fall = shape(rng.standard_normal(n), band(350, 3800, .8))
    save('pour', fall[:, None] / fall.std() * .5 * [1., .9] + np.roll(fall, 5003)[:, None] / fall.std() * [.12, -.12] + bubbles(4., 900, 420, 2600) * 1.1, .6, 4)
