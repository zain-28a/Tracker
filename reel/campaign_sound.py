"""The sound of the short films: python3 campaign_sound.py say|slips|day <out.wav>. Times as in campaign.js."""
import sys
import numpy as np
from instruments import *

film, path = sys.argv[1:]


def ending(at, length):
    for i, note in enumerate(('D4', 'F4', 'A4', 'C5', 'D5', 'F5', 'A5', 'C6', 'D6')):
        put(at + 0.1 + i * 0.045, glass(HZ[note], 1.8, 0.6), 0.05, -0.7 + 0.17 * i, 0.55)
    put(at - 0.55, sweep(0.75, 300, 3000, peak=0.8), 0.3, 0, 0.35)
    pour(at + 0.12, length)


if film == 'say':
    LENGTH, END = 15.6, 12.9
    stage(LENGTH)
    pad(['D2', 'A2', 'D3'], 0.5, 5.4, 0.15)
    pad(['Bb1', 'F3', 'D3', 'A3'], 4.6, 9.0, 0.15, cut=1200)
    pad(['G2', 'D3', 'F3', 'C4'], 8.1, 12.9, 0.15, cut=1200)
    ignite()
    # Each word is set down like a key; what is understood lights up as glass; the line lands.
    # How many words each language writes does not change the beat: it goes by the longest.
    for at, lit, land, note in ((1.75, (1, 2), 'D5', 'A4'), (5.0, (1, 2), 'F5', 'C5'), (8.4, (1,), 'A5', 'D5')):
        for i in range(3 if at != 8.4 else 2):
            for k in range(3):
                put(at + i * 0.34 + k * 0.075, wood(560 + 70 * ((i + k) % 3), 0.05), 0.2, -0.25 + 0.2 * i, 0.12)
        for i in lit:
            put(at + (i + 1) * 0.34 + 0.16, glass(HZ[note], 1.3, 0.7), 0.1, 0.2 - 0.3 * i, 0.5)
            note = land
        put(at + 2.45, sweep(0.6, 1900, 420, peak=0.45), 0.22, 0, 0.3)
        put(at + 2.95, wood(180, 0.2), 0.42, 0, 0.15)
        put(at + 2.97, glass(HZ[land], 1.8), 0.14, 0, 0.5)
    ending(END, LENGTH)
elif film == 'day':
    LENGTH, END = 15.4, 11.7
    stage(LENGTH)
    pad(['D2', 'A2', 'D3'], 0.4, 4.4, 0.15)
    pad(['Bb1', 'F3', 'D3', 'A3'], 3.5, 8.2, 0.15, cut=1200)
    pad(['G2', 'D3', 'F3', 'C4'], 7.3, 11.8, 0.15, cut=1200)
    ignite()
    put(1.55, sweep(0.5, 300, 1400, peak=0.5), 0.2, 0, 0.3)
    for i, (at, note) in enumerate(((1.9, 'A4'), (3.75, 'C5'), (5.6, 'D5'), (7.45, 'F5'), (9.3, 'A5'))):
        # The hours run by under the slide of the screen, and it clicks into its place.
        for k in range(11):
            x = k / 10
            put(at - 0.02 + 0.62 * x ** 1.5, wood(480 + 150 * np.sin(np.pi * x), 0.05), 0.05 + 0.1 * np.sin(np.pi * x), 0.5 - x, 0.12)
        if i:
            put(at - 0.03, sweep(0.5, 1500, 560, peak=0.35), 0.24, np.linspace(0.7, -0.4, int(SR * 0.5)), 0.22)
        put(at + 0.62, wood((165, 185, 175, 196, 147)[i], 0.2), 0.46, 0, 0.15)
        put(at + 0.64, glass(HZ[note], 1.7, 0.6), 0.13, 0.1, 0.5)
    t = span(0.7)  # the pen of the evening
    stroke = band(noise(len(t)), 1300, 3600) * np.abs(np.sin(2 * np.pi * 2.6 * t)) ** 0.7 * smooth(0, .05, t) * (1 - smooth(.55, .7, t))
    put(8.25, stroke, 0.05, 0.3 * np.sin(2 * np.pi * 1.3 * t), 0.15)
    ending(END, LENGTH)
else:
    LENGTH, END = 14.6, 11.2
    stage(LENGTH)
    pad(['D2', 'A2', 'D3'], 0.5, 4.6, 0.15)
    pad(['G2', 'D3', 'G3'], 3.8, 8.8, 0.15)
    pad(['Bb1', 'F3', 'D3', 'A3'], 8.0, 11.4, 0.15, cut=1200)
    ignite()
    for at, low, high, touch in ((1.7, 'D4', 'F4', 220), (2.95, 'F4', 'G4', 250), (4.2, 'G4', 'A4', 285)):
        bend(at, 0.42, HZ[low], HZ[high], 0.11)
        put(at - 0.02, sweep(0.5, 500, 1500, peak=0.4), 0.12, 0.1, 0.3)
        put(at + 0.05, wood(touch), 0.38, 0.15, 0.15)
    # It hangs there, and is heard to.
    t = span(3.9)
    put(4.8, voice(HZ['A4'] * (1 + 0.003 * np.sin(2 * np.pi * 4.2 * t)), smooth(0, .6, t) * (1 - smooth(3.1, 3.9, t)), (1, .25, .15, .05, .05)), 0.03, 0.3, 0.5)
    bend(8.6, 0.55, HZ['A4'], HZ['D4'], 0.11, 0.25)
    put(8.55, sweep(0.7, 1800, 350, peak=0.5), 0.2, 0.2, 0.3)
    put(9.15, weight(HZ['D2'] / 2, 1.2, 0.8), 0.28, 0, 0.15)
    put(9.15, wood(170, 0.2), 0.5, 0.15, 0.15)
    put(9.17, glass(HZ['A5'], 1.8), 0.14, 0.1, 0.5)
    put(9.29, glass(HZ['D6'], 2.2), 0.14, 0.2, 0.5)
    ending(END, LENGTH)
finish(path)
