#!/usr/bin/env python3
"""Writes the song in Stephen's music box (specs/stephens-reiver SR12): four layers of one loop.

It also writes his gun, his crown and his hit marks. Every sound is made here from plain waves and every note is our own, so there is nothing to licence.
  python3 tools/audio/reiver_song.py assets/music/reiver assets/sounds      (needs numpy, scipy and ffmpeg)
"""
import subprocess, sys, tempfile, os
import numpy as np
from scipy.signal import butter, sosfilt
from scipy.io import wavfile

SR = 44100
BPM = 152.0
BEAT = 60.0 / BPM
BARS = 8
N = int(round(BARS * 4 * BEAT * SR))
rng = np.random.default_rng(1226)


def filt(x, kind, hz, order=2):
    return sosfilt(butter(order, hz, kind, fs=SR, output="sos"), x)


def midi(n):
    return 440.0 * 2 ** ((n - 69) / 12)


def put(track, at_beats, sound, gain=1.0):
    """Adds a sound. What rings past the end comes back at the start, so the loop has no seam."""
    i = int(at_beats * BEAT * SR)
    idx = (i + np.arange(len(sound))) % N
    np.add.at(track, idx, sound * gain)


def env(n, attack, decay):
    t = np.arange(n) / SR
    return np.minimum(t / attack, 1.0) * np.exp(-t / decay)


def saw(f, n, phase=0.0):
    t = np.arange(n) / SR
    p = (f * t + phase) if np.isscalar(f) else np.cumsum(f) / SR + phase
    return 2 * (p % 1.0) - 1


def drum(low, n=0.5, snap=0.3):
    n = int(n * SR)
    t = np.arange(n) / SR
    f = low * (1 + 1.6 * np.exp(-t / 0.018))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(n, 0.001, 0.13) + snap * filt(rng.normal(size=n), "lowpass", 2400) * env(n, 0.0005, 0.012)


def snare():
    n = int(0.3 * SR)
    return 0.55 * np.sin(2 * np.pi * 190 * np.arange(n) / SR) * env(n, 0.001, 0.05) + 0.5 * filt(rng.normal(size=n), "highpass", 1500) * env(n, 0.0005, 0.07)


def hat():
    n = int(0.06 * SR)
    return filt(rng.normal(size=n), "highpass", 7500) * env(n, 0.0005, 0.016)


# E minor with a raised sixth, like many old reels. One root for each bar.
ROOTS = [40, 40, 43, 38, 40, 40, 36, 38]


def drums():
    x = np.zeros(N)
    for bar in range(BARS):
        b = bar * 4
        for at, g in [(0, 1), (0.75, .6), (1.5, .8), (2.5, .9), (3.25, .5)]:
            put(x, b + at, drum(54), g)
        for at in (1, 3):
            put(x, b + at, snare(), .8)
        for i in range(8):
            put(x, b + i * .5, hat(), .28 if i % 2 else .18)
        if bar % 4 == 3:                        # war drums fill
            for i in range(8):
                put(x, b + 2 + i * .25, drum(118 - 9 * i, .3), .55)
    return x


def bass():
    x = np.zeros(N)
    for bar, r in enumerate(ROOTS):
        for i in range(8):
            n = int(.5 * BEAT * SR * .92)
            f = midi(r - 12 + (12 if i in (3, 6) else 0))
            put(x, bar * 4 + i * .5, filt(np.tanh(2.2 * saw(f, n)), "lowpass", 900) * env(n, .004, .3), .8)
    return x


def guitar():
    x = np.zeros(N)
    for bar, r in enumerate(ROOTS):
        # Chugs, then an open chord that rings: (beat, length, muted)
        for at, long, mute in [(0, .9, 0), (1, .25, 1), (1.25, .25, 1), (1.5, .9, 0), (2.5, .25, 1), (2.75, .25, 1), (3, .95, 0)]:
            n = int(long * BEAT * SR * (1 if mute else 1.15))
            chord = sum(saw(midi(r + k) * d, n, p) for k, d, p in [(0, 1, 0), (7, 1.001, .3), (12, .999, .6), (0, 1.004, .5)])
            g = np.tanh(5.5 * filt(chord, "highpass", 90))
            g = filt(filt(g, "lowpass", 1100 if mute else 3800), "highpass", 110)
            put(x, bar * 4 + at, g * env(n, .002, .07 if mute else .7), .5)
    return x


# The reel: eighth notes, a number is a note and 0 holds the one before.
REEL = [64, 67, 71, 67, 76, 0, 74, 71,  73, 71, 69, 71, 67, 64, 62, 64,
        67, 0, 71, 74, 79, 78, 76, 74,  69, 66, 69, 74, 73, 69, 66, 62,
        64, 67, 71, 67, 76, 0, 79, 78,  76, 74, 73, 74, 71, 67, 66, 64,
        72, 0, 76, 72, 79, 76, 74, 72,  74, 78, 81, 78, 76, 74, 71, 66]


def fiddle():
    x = np.zeros(N)
    i = 0
    while i < len(REEL):
        held = 1
        while i + held < len(REEL) and REEL[i + held] == 0:
            held += 1
        n = int(held * .5 * BEAT * SR * 1.06)
        t = np.arange(n) / SR
        slide = -0.35 * np.exp(-t / .025)
        vib = .16 * np.sin(2 * np.pi * 5.8 * t) * np.clip(t / .15, 0, 1)
        f = midi(REEL[i] + slide + vib)
        tone = saw(f, n) + .6 * saw(f * 1.003, n, .4) + .25 * saw(f * 2, n, .2)
        tone = np.tanh(2.6 * tone)              # a fiddle that screams like a guitar
        tone = filt(filt(tone, "lowpass", 4600), "highpass", 260)
        tone += .05 * filt(rng.normal(size=n), "bandpass", [1800, 5200])
        shape = np.minimum(t / .012, 1) * np.minimum((t[-1] - t) / .03, 1)
        put(x, i * .5, tone * shape, .42 * (1.15 if i % 4 == 0 else 1))
        i += held
    echo = np.roll(x, int(.75 * BEAT * SR)) * .22
    return x + echo


def gun(low, n, crack, boom, tail):
    """A crack, a boom under it, and the echo off the hills."""
    n = int(n * SR)
    t = np.arange(n) / SR
    x = crack * filt(rng.normal(size=n), "highpass", 1800) * env(n, .0003, .02)
    x += boom * np.sin(2 * np.pi * np.cumsum(low * (1 + 2.2 * np.exp(-t / .02))) / SR) * env(n, .001, .12)
    x += tail * filt(rng.normal(size=n), "lowpass", 900) * env(n, .002, .28)
    return np.tanh(1.6 * x)


def bell(notes, n):
    n = int(n * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for i, k in enumerate(notes):
        at = int(i * .07 * SR)
        ring = sum(np.sin(2 * np.pi * midi(k) * m * t) * np.exp(-t * (3 + 2 * m)) * g for m, g in [(1, 1), (2.01, .5), (3.02, .25), (5.4, .12)])
        x[at:] += ring[:n - at]
    return x


SOUNDS = {"reiver_gun": lambda: (gun(70, .7, .8, .9, .35), .75), "reiver_heartseeker": lambda: (gun(44, 1.4, 1, 1.5, .8), .95),
          "reiver_twin": lambda: (gun(58, .8, 1, 1.2, .5), .85), "reiver_crown": lambda: (bell([76, 79, 83, 88], 1.1), .5),
          "reiver_weak": lambda: (bell([95], .25), .35)}


def main():
    out = sys.argv[1]
    for name, make in SOUNDS.items():
        x, loud = make()
        wavfile.write(f"{sys.argv[2]}/{name}.wav", SR, (x / np.abs(x).max() * loud * 32767).astype(np.int16))
    os.makedirs(out, exist_ok=True)
    tracks = {"drums": (drums(), .8), "bass": (bass(), .5), "guitar": (guitar(), .42), "fiddle": (fiddle(), .4)}
    for name, (x, loud) in tracks.items():
        x = x / np.abs(x).max() * loud
        with tempfile.NamedTemporaryFile(suffix=".wav") as f:
            wavfile.write(f.name, SR, (x * 32767).astype(np.int16))
            subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", f.name, "-c:a", "libvorbis", "-q:a", "4", f"{out}/{name}.ogg"], check=True)


main()
