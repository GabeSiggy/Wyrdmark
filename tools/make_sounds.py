"""Writes Wyrdmark's placeholder sound effects into assets/sounds/ (game feel spec G3).
Every sound is synthesised here from sine waves and noise, so there are no licences to worry about.
Run:  python3 tools/make_sounds.py   then open Godot (or run --import) so it picks them up.
Swap any file for a real recording later; keep the file name."""
import math, os, random, struct, wave

RATE = 22050
random.seed(7)
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "sounds")


def env(t, total, attack=0.005, curve=4.0):
    if t < attack:
        return t / attack
    return max(0.0, 1.0 - (t - attack) / max(total - attack, 1e-6)) ** curve


def lowpass(samples, amount):
    out, y = [], 0.0
    for s in samples:
        y += amount * (s - y)
        out.append(y)
    return out


def noise(n):
    return [random.uniform(-1, 1) for _ in range(n)]


def write(name, samples, gain=0.8):
    peak = max(1e-6, max(abs(s) for s in samples))
    data = b"".join(struct.pack("<h", int(max(-1, min(1, s / peak * gain)) * 32767)) for s in samples)
    with wave.open(os.path.join(OUT, name + ".wav"), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(data)


def make(seconds, fn):
    n = int(seconds * RATE)
    return [fn(i / RATE, seconds) for i in range(n)]


def thud(freq, seconds, click=0.3):
    nz = lowpass(noise(int(seconds * RATE)), 0.3)
    return [math.sin(2 * math.pi * freq * t * (1 - 0.4 * t / seconds)) * env(t, seconds, 0.002, 3) + nz[i] * click * env(t, seconds * 0.3, 0.001, 2)
            for i, t in enumerate(i / RATE for i in range(int(seconds * RATE)))]


def sweep_noise(seconds, a0, a1, curve=2.0, rising=False):
    nz = noise(int(seconds * RATE))
    out, y = [], 0.0
    for i, s in enumerate(nz):
        t = i / RATE
        k = t / seconds
        amt = a0 + (a1 - a0) * k
        y += amt * (s - y)
        e = (k ** curve) if rising else env(t, seconds, 0.02, curve)
        out.append(y * e)
    return out


os.makedirs(OUT, exist_ok=True)
# Hits on enemies, one per damage school.
write("hit_physical", thud(110, 0.16, 0.5))
write("hit_stone", thud(180, 0.14, 0.7))
write("hit_shadow", [a + b for a, b in zip(thud(70, 0.25, 0.2), make(0.25, lambda t, T: math.sin(2 * math.pi * 73 * t) * env(t, T, 0.01, 2)))])
crack = noise(int(0.18 * RATE))
write("hit_lightning", [crack[i] * env(i / RATE, 0.18, 0.001, 5) * (1 if random.random() < 0.6 else 0.2) + 0.3 * math.sin(2 * math.pi * 1800 * i / RATE) * env(i / RATE, 0.1, 0.001, 3) for i in range(len(crack))])
write("hit_water", sweep_noise(0.3, 0.5, 0.05, 2.0))
write("hit_nature", [a * 0.7 + 0.3 * math.sin(2 * math.pi * 660 * i / RATE) * env(i / RATE, 0.2, 0.002, 3) for i, a in enumerate(thud(150, 0.2, 0.4))])
# Extra ping layered on a critical hit.
write("crit", make(0.25, lambda t, T: (math.sin(2 * math.pi * 1250 * t) + 0.5 * math.sin(2 * math.pi * 1875 * t)) * env(t, T, 0.002, 3)))
# Getting hit.
write("player_hurt", thud(75, 0.22, 0.4))
# Casting.
write("cast_start", make(0.35, lambda t, T: math.sin(2 * math.pi * (300 + 500 * t / T) * t) * math.sin(math.pi * t / T) * 0.6))
write("release_storm", make(0.22, lambda t, T: math.sin(2 * math.pi * (2200 - 1800 * t / T) * t) * env(t, T, 0.002, 2) + random.uniform(-0.3, 0.3) * env(t, T, 0.001, 6)))
write("release_knight", sweep_noise(0.28, 0.05, 0.6, 1.5))
write("release_seer", [a + b for a, b in zip(sweep_noise(0.18, 0.1, 0.5, 2.0), thud(260, 0.18, 0.1))])
# Boss tells.
write("boss_windup", make(1.0, lambda t, T: (sum(math.sin(2 * math.pi * 98 * k * t * (1 + 0.004 * math.sin(2 * math.pi * 5 * t))) / k for k in range(1, 6))) * min(1, t / 0.25) * min(1, (T - t) / 0.2)))
write("devour_inhale", sweep_noise(2.8, 0.02, 0.35, 1.5, rising=True))
write("slam", [a + b * 0.6 for a, b in zip(thud(48, 0.7, 0.6), sweep_noise(0.7, 0.4, 0.02, 3.0))])
write("harpoon_throw", sweep_noise(0.3, 0.6, 0.08, 1.5))
# Spenders (spenders spec SP40).
rumble = lowpass(noise(int(1.3 * RATE)), 0.06)
write("thunder", [(random.uniform(-1, 1) * env(i / RATE, 0.22, 0.001, 4) * 0.5) + rumble[i] * 3.0 * env(i / RATE, 1.3, 0.01, 2) + 0.6 * math.sin(2 * math.pi * 46 * i / RATE) * env(i / RATE, 0.6, 0.002, 3) for i in range(len(rumble))])
write("wave", [a + 0.6 * b for a, b in zip(sweep_noise(1.0, 0.08, 0.35, 1.2), lowpass(sweep_noise(1.0, 0.5, 0.05, 1.5), 0.2))])
write("axe", [a + b for a, b in zip(thud(62, 0.7, 0.7), make(0.7, lambda t, T: 0.35 * sum(math.sin(2 * math.pi * f * t) for f in (523, 831, 1310)) * env(t, T, 0.001, 3)))])
write("bones", [sum(env(t - k, 0.05, 0.001, 3) * math.sin(2 * math.pi * (700 + 230 * (j % 4)) * t) for j, k in enumerate((0.0, 0.07, 0.12, 0.2, 0.26, 0.35)) if 0 <= t - k < 0.05) + 0.25 * random.uniform(-1, 1) * env(t, 0.5, 0.05, 2) for t in (i / RATE for i in range(int(0.5 * RATE)))])
write("roots", [a + 0.5 * b for a, b in zip(thud(55, 0.8, 0.8), make(0.8, lambda t, T: math.sin(2 * math.pi * (90 + 60 * t / T) * t) * (0.5 + 0.5 * math.sin(2 * math.pi * 23 * t)) * env(t, T, 0.05, 2)))])
write("boulder", [a + 0.8 * b for a, b in zip(thud(70, 0.6, 1.0), sweep_noise(0.6, 0.5, 0.03, 3.0))])
print("wrote", len(os.listdir(OUT)), "sounds to", os.path.abspath(OUT))
# Ability screen: a stone tap with a bright rune ringing over it, and a softer one falling away.
def ring(freqs, seconds):
    return make(seconds, lambda t, T: sum(math.sin(2 * math.pi * f * t) * env(t, T, 0.003, 3 + k) / (k + 1) for k, f in enumerate(freqs)))
write("ui_slot", [a * 0.5 + b * 0.6 for a, b in zip(thud(210, 0.45, 0.5), ring([587, 880, 1319, 1761], 0.45))], 0.6)
write("ui_empty", [a * 0.6 + b * 0.3 for a, b in zip(thud(140, 0.25, 0.4), ring([440, 330], 0.25))], 0.5)
