"""The sound of the reel, made from nothing: python3 sound.py <out.wav>. Needs numpy and scipy.

One world: the line hums, light is air and glass, touches are soft wood, weight is a low D.
Every tone belongs to D minor pentatonic, so that nothing that happens is out of tune.
The times are those of T in reel.js.
"""
import sys
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, sosfilt

SR, LENGTH = 48000, 31.2
SPLIT, MERGE, OUT, BACK = 1.15, 3.3, 5.7, 7.75
SLIP, HOME, DONE = (9.75, 10.55), 11.5, 12.05
PHONE, SCREENS = 12.95, (13.1, 14.75, 16.2, 17.65, 19.1, 20.55)
APART, JOIN, NAME, FALL, WORDS, GET = 22.25, 23.7, 25.0, 26.35, (27.35, 27.85), 28.7

rng = np.random.default_rng(7)
N = int(SR * LENGTH)
dry, wet = np.zeros((N, 2)), np.zeros((N, 2))
HZ = {n: 440 * 2 ** ((m - 69) / 12) for n, m in dict(
    D1=26, D2=38, A2=45, D3=50, F3=53, G3=55, A3=57, C4=60, D4=62, F4=65, G4=67, A4=69, C5=72, D5=74, F5=77, G5=79,
    A5=81, C6=84, D6=86, F6=89, Bb1=34, Bb2=46, G2=43, F2=41).items()}


def span(seconds):
    return np.arange(int(SR * seconds)) / SR


def band(x, low, high, order=2):
    return sosfilt(butter(order, [low, high], 'band', fs=SR, output='sos'), x)


def lowpass(x, f, order=2):
    return sosfilt(butter(order, f, fs=SR, output='sos'), x)


def noise(n):
    return rng.standard_normal(n)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def put(at, sound, gain=1.0, pan=0.0, space=0.25):
    """`pan` -1 to 1, or one for each sample. `space`: how much of it the room answers."""
    i = int(at * SR)
    sound = sound[:max(0, N - i)]
    pan = np.broadcast_to(pan, sound.shape) if np.ndim(pan) == 0 else pan[:len(sound)]
    angle = (pan + 1) * np.pi / 4
    pair = np.stack([sound * np.cos(angle), sound * np.sin(angle)], 1) * gain
    dry[i:i + len(sound)] += pair * (1 - space * 0.4)
    wet[i:i + len(sound)] += pair * space


def sweep(seconds, f0, f1, width=0.7, peak=0.6):
    """Air: noise through a band that travels. Crossfaded in steps, so it glides."""
    t = span(seconds)
    steps, raw, out = 24, noise(len(t)), np.zeros(len(t))
    centres = np.geomspace(f0, f1, steps)
    place = t / seconds * (steps - 1)
    for k, f in enumerate(centres):
        share = np.clip(1 - np.abs(place - k), 0, 1)
        out += band(raw, f * (1 - width / 2), min(f * (1 + width / 2), 20000)) * share / np.sqrt(f * width) * 40
    x = t / seconds
    return out * np.where(x < peak, smooth(0, peak, x) ** 1.6, 1 - smooth(peak, 1, x))


def glass(f, seconds=1.6, bright=1.0):
    """A struck glass: a clear tone with two inharmonic partials that die first."""
    t = span(seconds)
    s = np.sin(2 * np.pi * f * t) * np.exp(-t * 3.4)
    s += 0.32 * bright * np.sin(2 * np.pi * f * 2.76 * t) * np.exp(-t * 9)
    s += 0.12 * bright * np.sin(2 * np.pi * f * 5.4 * t) * np.exp(-t * 22)
    s += 0.25 * np.sin(2 * np.pi * f / 2 * t) * np.exp(-t * 5)
    return s * smooth(0, 0.004, t)


def wood(f=190, seconds=0.16):
    """A soft touch: what a good button would sound like."""
    t = span(seconds)
    s = np.sin(2 * np.pi * f * (t + 0.004 * np.exp(-t * 90))) * np.exp(-t * 42)
    return (s + 0.35 * lowpass(noise(len(t)), 2600) * np.exp(-t * 260)) * smooth(0, 0.0015, t)


def weight(f=HZ['D1'], seconds=1.8, drop=1.6):
    """Something large comes to rest."""
    t = span(seconds)
    phase = 2 * np.pi * np.cumsum(f * (1 + drop * np.exp(-t * 16))) / SR
    s = np.sin(phase) + 0.45 * np.sin(2 * phase) * np.exp(-t * 4) + 0.3 * np.sin(4 * phase) * np.exp(-t * 7)
    return np.tanh(1.3 * s) * np.exp(-t * 2.4) * smooth(0, 0.006, t)


def voice(hz, amp, harmonics=(1, .42, .2, .1, .05)):
    """A line's hum: `hz` and `amp` follow the picture, sample by sample."""
    phase = 2 * np.pi * np.cumsum(hz) / SR
    return amp * sum(a * np.sin(phase * (k + 1)) for k, a in enumerate(harmonics))


def pad(notes, start, end, gain, rise=1.2, fall=1.4, cut=900):
    t = span(end - start)
    for k, note in enumerate(notes):
        for side in (-1, 1):
            f = HZ[note] * (1 + side * 0.0016)
            s = sum(np.sin(2 * np.pi * f * h * t + rng.uniform(0, 6)) / h ** 1.5 for h in range(1, 7))
            s = band(s, 85, cut) * (1 + 0.12 * np.sin(2 * np.pi * (0.13 + 0.05 * k) * t + k))
            put(start, s * smooth(0, rise, t) * (1 - smooth(end - start - fall, end - start, t)), 0.24 * gain / len(notes), side * 0.65, 0.45)


# The room under it all, moving with the story.
pad(['D2', 'A2', 'D3'], 0.5, 6.6, 0.15)
pad(['Bb1', 'F3', 'D3', 'A3'], 5.6, 9.9, 0.15, cut=1200)
pad(['G2', 'D3', 'G3'], 9.0, 13.4, 0.13)
pad(['D2', 'A2', 'F3', 'C4'], 12.6, 18.2, 0.14)
pad(['Bb1', 'F2', 'D3', 'A3'], 17.2, 22.8, 0.14)
pad(['G2', 'D3', 'F3'], 21.9, 25.2, 0.12)

# Light runs in, and holds.
put(0.1, sweep(1.0, 260, 5200, peak=0.78), 0.34, np.linspace(-0.9, 0.7, int(SR)), 0.35)
put(0.84, weight(seconds=1.5), 0.42, 0, 0.15)
for note, late in (('D4', 0), ('A4', .03), ('D5', .06)):
    put(0.84 + late, glass(HZ[note], 2.2, 0.5), 0.09, 0, 0.6)


def two_lines(start, join, gain):
    """One tone comes apart to both ears and finds itself again."""
    t = span(join - start + 1.5)
    apart = smooth(0, 0.8, t) * (1 - smooth(join - start, join - start + 0.62, t))
    level = smooth(0, 0.35, t) * (1 - smooth(join - start + 0.5, join - start + 1.4, t))
    put(start, voice(HZ['D4'] * 2 ** (apart * 3 / 12), level), gain, 0.85 * apart, 0.4)
    wander = HZ['D4'] * 2 ** (-apart * (2 + 0.35 * np.sin(2 * np.pi * 0.9 * t)) / 12)
    put(start, voice(wander, level), gain, -0.85 * apart, 0.4)
    put(start - 0.05, sweep(0.95, 500, 1900, peak=0.35), gain * 4.5, 0, 0.3)
    put(join - 0.25, sweep(0.95, 2200, 420, peak=0.72), gain * 4.5, 0, 0.3)
    put(join + 0.55, weight(HZ['D2'] / 2, 1.2, 1.0), gain * 8, 0, 0.15)
    put(join + 0.55, glass(HZ['D5'], 2), gain * 2.6, 0, 0.5)


two_lines(SPLIT, MERGE, 0.034)

# Now passes, and what was planned becomes what happened.
for v, note, pan in ((32 / 260, 'D5', -.5), (86 / 260, 'F5', -.25), (198 / 260, 'A5', .1)):
    a, b = 0, 1
    for _ in range(30):
        m = (a + b) / 2
        a, b = (m, b) if m * m * (3 - 2 * m) < v else (a, m)
    put(MERGE + 0.5 + 1.6 * a, glass(HZ[note], 1.5), 0.24, pan, 0.45)
    put(MERGE + 0.5 + 1.6 * a, wood(260), 0.3, pan, 0.1)

# Out to the year and back: the days click past, ever faster, then slower.
put(OUT - 0.05, sweep(1.75, 2600, 240, peak=0.4), 0.34, 0, 0.35)
put(BACK - 0.05, sweep(1.55, 260, 2400, peak=0.6), 0.32, 0, 0.35)
for start, length, count in ((OUT + 0.12, 1.15, 26), (BACK + 0.1, 1.0, 20)):
    for i in range(count):
        x = i / (count - 1)
        when = start + length * (0.5 + 0.5 * np.sign(x - .5) * abs(2 * x - 1) ** 1.7)
        put(when, wood(420 + 160 * np.sin(np.pi * x), 0.05), 0.05 + 0.05 * np.sin(np.pi * x), 0.7 * (1 - 2 * x), 0.15)
put(OUT + 1.35, weight(seconds=1.6), 0.26, 0, 0.2)
put(OUT + 1.35, glass(HZ['A4'], 2.2, 0.4) + glass(HZ['D5'], 2.2, 0.4), 0.07, 0, 0.6)


def bend(at, seconds, f0, f1, gain, hold=0.5):
    t = span(seconds + hold)
    hz = f0 * (f1 / f0) ** smooth(0, seconds, t)
    amp = smooth(0, 0.03, t) * (1 - smooth(seconds, seconds + hold, t))
    put(at, voice(hz, amp, (1, .3, .22, .06, .08)), gain, 0.15, 0.45)


# It slips a lane, and another; it comes home; it is done.
bend(SLIP[0], 0.42, HZ['D4'], HZ['F4'], 0.10)
put(SLIP[0] + 0.05, wood(230), 0.3, 0.1, 0.15)
bend(SLIP[1], 0.42, HZ['F4'], HZ['A4'], 0.10)
put(SLIP[1] + 0.05, wood(270), 0.3, 0.1, 0.15)
bend(HOME, 0.6, HZ['A4'], HZ['D4'], 0.10, 0.25)
put(DONE, wood(170, 0.2), 0.45, 0.1, 0.15)
put(DONE + 0.02, glass(HZ['A5'], 1.6), 0.13, 0.1, 0.5)
put(DONE + 0.13, glass(HZ['D6'], 2.0), 0.13, 0.15, 0.5)

# The phone rises, and its screens pass like cards of heavy paper.
put(PHONE - 0.1, sweep(1.05, 170, 950, peak=0.55), 0.42, 0, 0.3)
put(PHONE + 0.5, weight(HZ['D2'] / 2, 1.1, 0.8), 0.24, 0, 0.15)
for i, at in enumerate(SCREENS[1:]):
    put(at - 0.03, sweep(0.42, 1500, 620, peak=0.35), 0.2, np.linspace(0.7, -0.4, int(SR * 0.42)), 0.2)
    put(at + 0.24, wood((165, 185, 165, 196, 147)[i], 0.2), 0.4, -0.05, 0.15)
    put(at + 0.25, glass(HZ[('A4', 'C5', 'D5', 'F5', 'A5')[i]], 1.4, 0.5), 0.055, 0.1, 0.55)
for i in range(9):  # written
    put(SCREENS[0] + 0.5 + i * 0.083 + rng.uniform(-.014, .014), wood(620 + rng.uniform(-90, 90), 0.045), 0.13, 0.1 + 0.03 * i, 0.1)
for i in range(3):  # timed
    put(SCREENS[2] + 0.55 + i * 0.3, wood((700, 560, 700)[i], 0.05), 0.15, (-.3, .3, -.3)[i], 0.2)
t = span(0.75)  # drawn
stroke = band(noise(len(t)), 1300, 3600) * np.abs(np.sin(2 * np.pi * 2.6 * t)) ** 0.7 * smooth(0, .05, t) * (1 - smooth(.6, .75, t))
put(SCREENS[4] + 0.45, stroke, 0.06, 0.35 * np.sin(2 * np.pi * 1.3 * t), 0.15)

# Two devices, apart and one again.
two_lines(APART, JOIN, 0.032)
for i, (note, pan) in enumerate((('D5', -.6), ('G5', .6), ('F5', -.6), ('A5', .6))):
    put(APART + 0.45 + i * 0.15, glass(HZ[note], 1.2), 0.085, pan, 0.4)

# The name: it rises, the p lets go, light pours, and all of it rings.
for i, note in enumerate(('D4', 'F4', 'A4', 'C5', 'D5', 'F5', 'A5', 'C6', 'D6', 'F6')):
    put(NAME + 0.12 + i * 0.045, glass(HZ[note], 1.8, 0.6), 0.05, -0.7 + 0.155 * i, 0.55)
put(NAME - 0.35, sweep(0.95, 300, 3000, peak=0.75), 0.3, 0, 0.35)
put(NAME + 0.2, weight(HZ['D2'] / 2, 1.2, 0.8), 0.24, 0, 0.15)
bend(FALL, 0.4, HZ['D5'], HZ['D4'] / 1.5, 0.05, 0.05)
HIT = FALL + 0.43
put(HIT, weight(seconds=3.4, drop=2.2), 0.6, 0, 0.2)
put(HIT, sweep(1.6, 2400, 300, width=1.1, peak=0.04), 0.36, 0, 0.55)
for note, late, pan in (('D3', 0, 0), ('A3', .01, -.3), ('D4', .02, .3), ('F4', .03, -.5), ('A4', .05, .5), ('C5', .07, -.2), ('D5', .1, .2)):
    put(HIT + late, glass(HZ[note], 4, 0.35), 0.13, pan, 0.6)
pad(['D2', 'A2', 'D3', 'F3', 'A3', 'C4'], HIT, LENGTH, 0.42, rise=0.25, fall=2.2, cut=1500)
put(HIT + 0.5, wood(150, 0.22), 0.4, 0, 0.15)
put(WORDS[0], sweep(0.7, 700, 1500, peak=0.3), 0.07, 0.3, 0.4)
put(WORDS[1], sweep(0.7, 700, 1500, peak=0.3), 0.07, -0.3, 0.4)
put(GET, wood(210, 0.2), 0.42, 0, 0.2)
put(GET + 0.03, glass(HZ['A5'], 1.8) + 0.8 * glass(HZ['D6'], 1.8), 0.09, 0, 0.55)

# A dark, wide room.
t = span(2.9)
room = np.stack([lowpass(noise(len(t)), 5200) * np.exp(-t * 2.5) * smooth(0, 0.018, t) for _ in range(2)], 1)
room /= np.sqrt((room ** 2).sum(0))
mix = dry + np.stack([fftconvolve(wet[:, c], room[:, c])[:N] for c in range(2)], 1) * 0.95
mix = sosfilt(butter(2, 28, 'high', fs=SR, output='sos'), mix, axis=0)
# A breath of silence before the light pours.
clock = np.arange(N) / SR
mix *= (1 - 0.6 * smooth(FALL + 0.12, HIT - 0.03, clock) * (clock < HIT))[:, None]
mix *= (1 - smooth(LENGTH - 0.5, LENGTH - 0.02, clock))[:, None]
mix = np.tanh(mix / np.abs(mix).max() * 1.25) * 0.8


wavfile.write(sys.argv[1], SR, (mix * 32767).astype(np.int16))
