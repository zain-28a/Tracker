"""The instruments of the films. One world: the line hums, light is air and glass, touches are
soft wood, weight is a low D. Every tone belongs to D minor pentatonic, so that nothing that
happens is out of tune. Needs numpy and scipy."""
import numpy as np
from scipy.io import wavfile
from scipy.signal import butter, fftconvolve, sosfilt

SR = 48000
rng = np.random.default_rng(7)
N, dry, wet = 0, None, None


def stage(seconds):
    """An empty film of this length."""
    global N, dry, wet
    N = int(SR * seconds)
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


def bend(at, seconds, f0, f1, gain, hold=0.5):
    t = span(seconds + hold)
    hz = f0 * (f1 / f0) ** smooth(0, seconds, t)
    amp = smooth(0, 0.03, t) * (1 - smooth(seconds, seconds + hold, t))
    put(at, voice(hz, amp, (1, .3, .22, .06, .08)), gain, 0.15, 0.45)


def finish(path, breath=None):
    """Puts it in a dark, wide room and writes it. `breath`: near silence from, until."""
    seconds = N / SR
    t = span(2.9)
    room = np.stack([lowpass(noise(len(t)), 5200) * np.exp(-t * 2.5) * smooth(0, 0.018, t) for _ in range(2)], 1)
    room /= np.sqrt((room ** 2).sum(0))
    mix = dry + np.stack([fftconvolve(wet[:, c], room[:, c])[:N] for c in range(2)], 1) * 0.95
    mix = sosfilt(butter(2, 28, 'high', fs=SR, output='sos'), mix, axis=0)
    clock = np.arange(N) / SR
    if breath:
        mix *= (1 - 0.6 * smooth(breath[0], breath[1] - 0.03, clock) * (clock < breath[1]))[:, None]
    mix *= (1 - smooth(seconds - 0.5, seconds - 0.02, clock))[:, None]
    mix = np.tanh(mix / np.abs(mix).max() * 1.25) * 0.8
    wavfile.write(path, SR, (mix * 32767).astype(np.int16))


def ignite():
    """Light runs in, and holds."""
    put(0.1, sweep(1.0, 260, 5200, peak=0.78), 0.34, np.linspace(-0.9, 0.7, int(SR)), 0.35)
    put(0.84, weight(seconds=1.5), 0.42, 0, 0.15)
    for note, late in (('D4', 0), ('A4', .03), ('D5', .06)):
        put(0.84 + late, glass(HZ[note], 2.2, 0.5), 0.09, 0, 0.6)


def pour(at, end):
    """The great chord at the end."""
    put(at, weight(seconds=3.4, drop=2.2), 0.6, 0, 0.2)
    put(at, sweep(1.6, 2400, 300, width=1.1, peak=0.04), 0.36, 0, 0.55)
    for note, late, pan in (('D3', 0, 0), ('A3', .01, -.3), ('D4', .02, .3), ('F4', .03, -.5), ('A4', .05, .5), ('C5', .07, -.2), ('D5', .1, .2)):
        put(at + late, glass(HZ[note], 4, 0.35), 0.13, pan, 0.6)
    pad(['D2', 'A2', 'D3', 'F3', 'A3', 'C4'], at, end, 0.42, rise=0.25, fall=2.2, cut=1500)
