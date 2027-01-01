"""The sound of the reel: python3 sound.py <out.wav>. The times are those of T in reel.js."""
import sys
import numpy as np
from instruments import *

LENGTH = 31.2
SPLIT, MERGE, OUT, BACK = 1.15, 3.3, 5.7, 7.75
SLIP, HOME, DONE = (9.75, 10.55), 11.5, 12.05
PHONE, SCREENS = 12.95, (13.1, 14.75, 16.2, 17.65, 19.1, 20.55)
APART, JOIN, NAME, FALL, WORDS, CREDIT = 22.25, 23.7, 25.0, 26.35, (27.35, 27.85), 28.7

stage(LENGTH)

# The room under it all, moving with the story.
pad(['D2', 'A2', 'D3'], 0.5, 6.6, 0.15)
pad(['Bb1', 'F3', 'D3', 'A3'], 5.6, 9.9, 0.15, cut=1200)
pad(['G2', 'D3', 'G3'], 9.0, 13.4, 0.13)
pad(['D2', 'A2', 'F3', 'C4'], 12.6, 18.2, 0.14)
pad(['Bb1', 'F2', 'D3', 'A3'], 17.2, 22.8, 0.14)
pad(['G2', 'D3', 'F3'], 21.9, 25.2, 0.12)

ignite()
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
pour(HIT, LENGTH)
put(HIT + 0.5, wood(150, 0.22), 0.4, 0, 0.15)
put(WORDS[0], sweep(0.7, 700, 1500, peak=0.3), 0.07, 0.3, 0.4)
put(WORDS[1], sweep(0.7, 700, 1500, peak=0.3), 0.07, -0.3, 0.4)
put(CREDIT + 0.1, glass(HZ['A5'], 2.4, 0.4) + 0.8 * glass(HZ['D6'], 2.4, 0.4), 0.06, 0, 0.55)

finish(sys.argv[1], (FALL + 0.12, HIT))
