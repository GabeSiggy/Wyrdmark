"""Writes the sounds of each weapon into assets/sounds/ (weapons spec W6): swing_<weapon> when it
moves and strike_<weapon> when it bites. Made from noise and sine waves, so nothing is licensed.

Run:  python tools/make_weapon_sounds.py   then open Godot (or run --import).
"""
import os
import wave

import numpy as np

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sounds")
rng = np.random.default_rng(41)


def T(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def fall(t, k, attack=.002):
    """Starts at once and dies away. A bigger k is shorter."""
    return np.minimum(1, t / attack) * np.exp(-k * t)


def swell(t, peak, width):
    return np.exp(-((t - peak) / width) ** 2)


def band(t, lo, hi):
    """Noise between two pitches."""
    f = np.fft.rfft(rng.standard_normal(len(t)))
    hz = np.fft.rfftfreq(len(t), 1 / RATE)
    f *= 1 / (1 + (lo / np.maximum(hz, 1)) ** 4) / (1 + (hz / hi) ** 4)
    out = np.fft.irfft(f, len(t))
    return out / np.abs(out).max()


def tone(t, start, end=None, bend=8.0):
    end = end or start
    hz = end + (start - end) * np.exp(-bend * t)
    return np.sin(2 * np.pi * np.cumsum(hz) / RATE)


def bell(t, hz, k, parts=((1, 1), (2.76, .6), (5.4, .35), (8.9, .2))):
    """Struck metal or bone: tones that don't line up, high ones die first."""
    return sum(a * np.sin(2 * np.pi * hz * m * t + m) * np.exp(-k * t * (1 + .35 * m)) for m, a in parts)


def late(x, seconds):
    n = int(seconds * RATE)
    return np.concatenate([np.zeros(n), x])[:len(x)]


def room(x, wet=.25):
    """A few quick echoes, like a stone hall."""
    out = x.copy()
    for s, g in ((.031, .6), (.053, .45), (.089, .3), (.137, .2)):
        out += late(x, s) * g * wet
    return out


def write(name, x, gain=.8):
    x = x * np.minimum(1, (len(x) - np.arange(len(x))) / (.02 * RATE))  # no click at the end
    x = np.tanh(1.4 * x / np.abs(x).max())
    data = (x / np.abs(x).max() * gain * 32767).astype("<i2").tobytes()
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data)


# The glaive: a cold cut, and voices from a grave.
t = T(.55)
choir = sum(np.sin(2 * np.pi * hz * t + 3 * np.sin(2 * np.pi * 5 * t + i)) for i, hz in enumerate((146, 174, 219)))
write("swing_barrow_knight", band(t, 700, 3800) * swell(t, .09, .055) + .16 * choir * swell(t, .20, .13))
write("strike_barrow_knight", room(1.1 * tone(t, 150, 55) * fall(t, 16) + .7 * band(t, 900, 6000) * fall(t, 38) + .35 * bell(t, 520, 11) + .13 * choir * fall(t, 7)))
# The cleaver: a ship's plate swung through the air. Everything on it rattles.
t = T(.7)
chain = sum(late(bell(t, hz, 55) * fall(t, 40), d) for hz, d in ((2100, .10), (2650, .15), (1900, .19), (2900, .26), (2300, .33)))
write("swing_wreck_cleaver", 1.2 * band(t, 90, 900) * swell(t, .13, .085) + .25 * chain)
write("strike_wreck_cleaver", room(1.5 * tone(t, 110, 34, 12) * fall(t, 9) + band(t, 200, 3000) * fall(t, 24) + .8 * bell(t, 187, 6, ((1, 1), (1.51, .8), (2.37, .7), (3.9, .5), (6.1, .3))) + .2 * chain, .4))
# The greatsword: a wave that rolls over and breaks.
t = T(.6)
write("swing_tide_greatsword", band(t, 350, 2600) * swell(t, .14, .10) * (1 + .5 * np.sin(2 * np.pi * 23 * t)) + .10 * tone(t, 420, 900, 6) * swell(t, .12, .07))
drops = sum(late(tone(t, hz, hz * 1.7, 30) * fall(t, 60), d) for hz, d in ((800, .06), (1150, .10), (950, .15), (1500, .21), (1250, .27)))
write("strike_tide_greatsword", 1.1 * tone(t, 210, 70) * fall(t, 18) + 1.1 * band(t, 500, 7000) * fall(t, 11) + .28 * drops + .22 * bell(t, 1320, 9))
# The living staff: green wood that creaks, leaves, and a stone that knocks.
t = T(.5)
creak = np.sign(np.sin(2 * np.pi * np.cumsum(38 + 30 * t / .5) / RATE)) * band(t, 300, 1400)
write("swing_ogham_seer", .7 * band(t, 2200, 8000) * swell(t, .10, .06) * (.6 + .4 * np.sin(2 * np.pi * 41 * t)) + .30 * creak * swell(t, .08, .05))
write("strike_ogham_seer", 1.1 * tone(t, 330, 190, 40) * fall(t, 30) + .5 * band(t, 400, 2500) * fall(t, 45) + .24 * sum(late(bell(t, hz, 8, ((1, 1), (2, .3))) * fall(t, 6), d) for hz, d in ((784, .02), (988, .07), (1175, .12))))
# The witchbone: teeth that rattle, and a breath.
t = T(.6)
teeth = sum(late(bell(t, 900 + 190 * (i * 7 % 5), 70, ((1, 1), (2.3, .5))) * fall(t, 60), .035 * i + .01) for i in range(7))
breath = band(t, 250, 1100) * (1 + .6 * np.sin(2 * np.pi * 31 * t))
write("swing_witchbone_staff", .5 * teeth + .6 * breath * swell(t, .16, .10))
write("strike_witchbone_staff", 1.0 * tone(t, 120, 62) * fall(t, 12) + .8 * bell(t, 640, 40, ((1, 1), (1.7, .7), (2.9, .4))) + .35 * teeth + .45 * breath * fall(t, 8))
# The unwritten staff: a nib that scratches a word, and a bell that means it is true.
t = T(.75)
scratch = band(t, 2600, 7500) * (np.sin(2 * np.pi * 17 * t) > -.1) * swell(t, .11, .07)
write("swing_unwritten_staff", .7 * scratch + .22 * bell(t, 1046, 7, ((1, 1), (2, .5), (3, .25))) * swell(t, .16, .12))
write("strike_unwritten_staff", room(.8 * bell(t, 523, 5, ((1, 1), (2, .6), (3.01, .45), (4.2, .25))) + .4 * tone(t, 180, 90) * fall(t, 22) + .3 * scratch, .5))
# The storm staff: air that tears, then thunder close by.
t = T(.6)
buzz = np.sign(np.sin(2 * np.pi * 118 * t)) * band(t, 1200, 7000)
write("swing_stormcaller", .8 * buzz * swell(t, .07, .05) + .4 * tone(t, 2600, 500, 14) * fall(t, 18))
snaps = sum(late(band(t, 1500, 9000) * fall(t, 90), d) for d in (0, .024, .041, .077, .11))
write("strike_stormcaller", 1.2 * snaps + .9 * tone(t, 130, 40, 10) * fall(t, 8) * (1 + .4 * band(t, 20, 90)) + .3 * band(t, 60, 400) * fall(t, 6))
print("wrote 14 weapon sounds to", os.path.abspath(OUT))
