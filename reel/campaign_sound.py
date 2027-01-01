"""The sound of the two short films: python3 campaign_sound.py say|slips <out.wav>. Times as in campaign.js."""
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
