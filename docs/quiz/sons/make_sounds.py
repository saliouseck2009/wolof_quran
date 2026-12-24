"""Makes the candidate sounds of the quiz (step N4), by computation only.

Nothing is recorded, downloaded or sampled: the files belong to the project.
Every sound imitates an object, with no melody and no ringing note, as
decided in PROPOSITION-ANIMATIONS.md (A2). Versions A to D: wood and paper.
Versions E to H, rounder: one family each (water, pebbles, gourd, cork).

Usage: python3 make_sounds.py [output folder, `ecoute` by default]
The same seed always gives the same files. Python alone, no package.
"""

import math
import random
import struct
import sys
import wave
from pathlib import Path

RATE = 44100

# How a piece of wood vibrates: (frequency ratio, level, decay ratio). The
# ratios are not harmonic and the decays are short, so no note is heard.
WOOD = [
    (1.00, 1.00, 1.00),
    (1.47, 0.55, 0.72),
    (2.09, 0.42, 0.52),
    (2.76, 0.30, 0.40),
    (3.90, 0.16, 0.26),
    (5.40, 0.09, 0.18),
]


class Sound:
    """A mono sound, built by adding pieces at a time in milliseconds."""

    def __init__(self, length_ms, seed):
        self.data = [0.0] * int(RATE * length_ms / 1000)
        self.random = random.Random(seed)
        self.air = 0.0

    def add(self, at_ms, samples, level=1.0):
        start = int(RATE * at_ms / 1000)
        for i, value in enumerate(samples[: max(0, len(self.data) - start)]):
            self.data[start + i] += value * level

    # The pieces ---------------------------------------------------------

    def modes(self, at, freq, decay_ms, level=1.0, table=WOOD):
        """A struck solid: damped vibrations that start together."""
        count = int(RATE * decay_ms * 7 / 1000)
        out = [0.0] * count
        attack = RATE * 0.0007
        for ratio, gain, damp in table:
            f = freq * ratio * (1 + self.random.uniform(-0.012, 0.012))
            if f > 14000:
                continue
            step = 2 * math.pi * f / RATE
            fall = math.exp(-1000 / (decay_ms * damp * RATE))
            env = gain
            for i in range(count):
                out[i] += env * math.sin(step * i)
                env *= fall
        for i in range(min(count, int(attack))):
            out[i] *= i / attack
        self.add(at, out, level)

    def noise(self, at, length_ms, low, high, shape, level=1.0):
        """Filtered noise; [shape] gives the level from 0 to 1 in time."""
        count = int(RATE * length_ms / 1000)
        raw = [self.random.uniform(-1, 1) for _ in range(count)]
        raw = band(raw, low, high)
        self.add(at, [v * shape(i / count) for i, v in enumerate(raw)], level)

    def tap(self, at, freq, decay_ms=22, level=1.0, hard=0.5):
        """A knock on wood, with the short noise of the contact."""
        self.modes(at, freq, decay_ms, level)
        self.noise(
            at, 9, 700, 2500 + 5000 * hard, lambda t: (1 - t) ** 4, level * hard
        )

    def crackle(self, at, length_ms, density, shape, level=1.0, low=1400, high=7500):
        """Paper that moves: many tiny folds, most of them faint."""
        count = int(RATE * length_ms / 1000)
        out = [0.0] * count
        for _ in range(int(density * length_ms / 1000)):
            where = self.random.random()
            start = int(where * count)
            size = int(RATE * self.random.uniform(0.0003, 0.0028))
            force = min(self.random.expovariate(3.2), 1.0) * shape(where)
            for i in range(min(size, count - start)):
                out[start + i] += (
                    force * self.random.uniform(-1, 1) * (1 - i / size) ** 2
                )
        self.add(at, band(out, low, high), level)

    def glide(self, at, start, end, slide_ms, decay_ms, level=1.0, second=0.12):
        """A round sound whose pitch moves at once: a drop, a cork."""
        count = int(RATE * decay_ms * 7 / 1000)
        attack = RATE * 0.0015
        out = []
        phase = 0.0
        for i in range(count):
            t = 1000 * i / RATE
            freq = end + (start - end) * math.exp(-t / slide_ms)
            phase += 2 * math.pi * freq / RATE
            env = math.exp(-t / decay_ms) * min(1.0, i / attack)
            out.append(env * (math.sin(phase) + second * math.sin(2 * phase)))
        self.add(at, out, level)

    def spread(self):
        """The air around the object: a short, dull tail, never a hall."""
        if not self.air:
            return
        dry = biquad(self.data, "low", 3800)
        wet = [0.0] * len(dry)
        for delay_ms, keep in ((11.3, 0.60), (13.9, 0.56), (17.1, 0.51), (19.7, 0.47)):
            delay = int(RATE * delay_ms / 1000)
            line = list(dry)
            for i in range(delay, len(line)):
                line[i] += line[i - delay] * keep
            for i in range(delay, len(line)):
                wet[i] += line[i - delay] * 0.25
        for i, value in enumerate(wet):
            self.data[i] += value * self.air

    def room(self):
        """A few early echoes, so that it does not sound glued to the ear."""
        dry = list(self.data)
        for delay_ms, gain in ((7.3, 0.13), (12.9, 0.09), (21.7, 0.055)):
            delay = int(RATE * delay_ms / 1000)
            for i in range(delay, len(dry)):
                self.data[i] += dry[i - delay] * gain


def biquad(samples, kind, freq, q=0.707):
    w = 2 * math.pi * min(freq, RATE * 0.45) / RATE
    cos, alpha = math.cos(w), math.sin(w) / (2 * q)
    if kind == "low":
        b0, b1, b2 = (1 - cos) / 2, 1 - cos, (1 - cos) / 2
    else:
        b0, b1, b2 = (1 + cos) / 2, -(1 + cos), (1 + cos) / 2
    a0, a1, a2 = 1 + alpha, -2 * cos, 1 - alpha
    x1 = x2 = y1 = y2 = 0.0
    out = []
    for x in samples:
        y = (b0 * x + b1 * x1 + b2 * x2 - a1 * y1 - a2 * y2) / a0
        x2, x1, y2, y1 = x1, x, y1, y
        out.append(y)
    return out


def band(samples, low, high):
    return biquad(biquad(samples, "high", low), "low", high)


def bump(t):
    return math.sin(math.pi * t) ** 1.5


# A right answer: light and quick, heard many times in a game. -----------


def right_a():
    """Two quick knocks on light wood."""
    s = Sound(330, 11)
    s.tap(0, 980, 20, 0.75, 0.5)
    s.tap(92, 1240, 24, 1.0, 0.55)
    return s


def right_b():
    """One clear knock."""
    s = Sound(260, 12)
    s.tap(0, 1120, 30, 1.0, 0.45)
    s.modes(0, 560, 18, 0.35)
    return s


def right_c():
    """A paper flicked, then a light knock."""
    s = Sound(380, 13)
    s.noise(0, 120, 1500, 6500, lambda t: t**2 * (1 - t) * 4, 0.30)
    s.crackle(0, 130, 900, lambda t: 0.3 + t, 0.9)
    s.tap(128, 1050, 22, 0.9, 0.5)
    return s


def right_d():
    """A small stamp on paper: approved."""
    s = Sound(320, 14)
    s.crackle(0, 26, 1200, lambda t: t, 0.5)
    s.modes(24, 235, 30, 0.8)
    s.modes(24, 640, 20, 0.75)
    s.noise(24, 40, 900, 4200, lambda t: (1 - t) ** 3, 0.55)
    s.crackle(75, 90, 500, lambda t: 1 - t, 0.35)
    return s


# A wrong answer: soft and low, it must never feel like a punishment. -----


def wrong_a():
    """One muffled knock."""
    s = Sound(280, 21)
    s.modes(0, 410, 26, 1.0)
    s.noise(0, 14, 400, 1500, lambda t: (1 - t) ** 3, 0.35)
    return s


def wrong_b():
    """Two muffled knocks, the second one lower."""
    s = Sound(420, 22)
    for at, freq, level in ((0, 520, 0.85), (135, 400, 1.0)):
        s.modes(at, freq, 24, level)
        s.noise(at, 12, 400, 1700, lambda t: (1 - t) ** 3, 0.3 * level)
    return s


def wrong_c():
    """A sheet of paper crumpled a little."""
    s = Sound(420, 23)
    s.crackle(0, 330, 1100, bump, 1.0, 900, 5200)
    s.noise(0, 330, 900, 3200, bump, 0.08)
    return s


def wrong_d():
    """Two strokes of an eraser."""
    s = Sound(420, 24)
    for at, low, high, level in ((0, 900, 3000, 1.0), (170, 700, 2400, 0.8)):
        s.noise(at, 130, low, high, bump, 0.55 * level)
        s.crackle(at, 130, 700, bump, 0.4 * level, low, high * 1.4)
    return s


# A medal: the coin of the app lies flat to the eye, on one side or the
# other, at 100, 227 and 407 ms, then stops about 900 ms after the page
# opens; confetti fall until 2000 ms. -------------------------------------

TURNS = (100, 227, 407)
LANDS = 900


def medal_a():
    """A knock at each turn of the coin, then a full one when it stops."""
    s = Sound(1500, 31)
    for i, at in enumerate(TURNS):
        s.tap(at, 820 + 130 * i, 20, 0.40 + 0.08 * i, 0.4)
    s.tap(LANDS - 230, 1000, 20, 0.5, 0.4)
    s.tap(LANDS, 760, 38, 1.0, 0.5)
    s.modes(LANDS, 380, 45, 0.55)
    return s


def medal_b():
    """A paper unrolled, then a seal pressed on it."""
    s = Sound(1500, 32)
    s.noise(60, 700, 1300, 5200, lambda t: bump(t) * (0.6 + 0.4 * t), 0.16)
    s.crackle(60, 720, 900, lambda t: 0.4 + 0.6 * bump(t), 0.75)
    s.modes(LANDS, 175, 48, 0.8)
    s.modes(LANDS, 470, 34, 0.9)
    s.noise(LANDS, 60, 600, 3200, lambda t: (1 - t) ** 3, 0.55)
    s.crackle(LANDS + 90, 260, 380, lambda t: (1 - t) ** 2, 0.4)
    return s


def medal_c():
    """A knock when the coin stops, then confetti that patter down."""
    s = Sound(2000, 33)
    s.tap(LANDS - 110, 940, 20, 0.6, 0.45)
    s.tap(LANDS, 760, 38, 1.0, 0.5)
    s.modes(LANDS, 380, 42, 0.5)
    for _ in range(46):
        t = s.random.random() ** 1.4
        s.tap(
            LANDS + 90 + 850 * t,
            s.random.uniform(1700, 3600),
            s.random.uniform(4, 9),
            s.random.uniform(0.05, 0.24) * (1 - 0.7 * t),
            0.5,
        )
    s.crackle(LANDS + 60, 850, 300, lambda t: 1 - t, 0.22)
    return s


# A coin held by the table: it clinks and stops at once, unlike a bell.
COIN = [
    (1.00, 0.55, 1.00),
    (1.61, 0.45, 0.85),
    (2.43, 0.35, 0.65),
    (3.37, 0.22, 0.45),
]


def medal_d():
    """A coin that turns on a wooden table and settles."""
    s = Sound(1500, 34)
    at, gap, level = 100.0, 165.0, 0.55
    while at < LANDS - 14:
        s.modes(at, 2350 + s.random.uniform(-90, 90), 17, level * 0.75, COIN)
        s.tap(at, 900 + s.random.uniform(-60, 60), 14, level * 0.55, 0.4)
        at += gap
        gap = max(gap * 0.80, 17)
        level = max(level * 0.93, 0.2)
    s.modes(LANDS, 2300, 24, 0.45, COIN)
    s.tap(LANDS, 700, 32, 0.9, 0.45)
    s.modes(LANDS, 350, 36, 0.4)
    return s


# Family E: water. --------------------------------------------------------


def drop(s, at, size=1.0, level=1.0):
    """A drop that falls in water; a bigger [size] is lower."""
    s.noise(at, 5, 1800, 7000, lambda t: (1 - t) ** 3, 0.10 * level)
    s.glide(at + 4, 640 / size, 1420 / size, 30, 19 * size, level)


def right_e():
    """A drop, with its small rebound."""
    s = Sound(360, 41)
    s.air = 0.5
    drop(s, 0, 1.0)
    drop(s, 96, 0.72, 0.30)
    return s


def wrong_e():
    """A bubble that sinks."""
    s = Sound(420, 42)
    s.air = 0.4
    s.glide(0, 690, 430, 45, 34, 1.0, 0.2)
    s.glide(120, 540, 360, 40, 26, 0.4, 0.2)
    return s


def medal_e():
    """A drop at each turn, a full one at the stop, then a light rain."""
    s = Sound(2000, 43)
    s.air = 0.55
    for i, at in enumerate(TURNS):
        drop(s, at, 0.95 - 0.08 * i, 0.38 + 0.06 * i)
    drop(s, LANDS, 1.25, 1.0)
    drop(s, LANDS + 105, 0.85, 0.4)
    for _ in range(20):
        t = s.random.random() ** 1.3
        drop(
            s,
            LANDS + 200 + 720 * t,
            s.random.uniform(0.42, 0.7),
            s.random.uniform(0.06, 0.2) * (1 - 0.7 * t),
        )
    return s


# Family F: pebbles. ------------------------------------------------------

STONE = [
    (1.00, 0.80, 1.00),
    (1.38, 0.70, 0.90),
    (1.83, 0.55, 0.75),
    (2.61, 0.35, 0.55),
    (3.44, 0.20, 0.40),
]


def pebble(s, at, size=1.0, level=1.0):
    """Two smooth stones that touch; a bigger [size] is lower."""
    s.modes(at, 1750 / size, 8 * size, 0.75 * level, STONE)
    s.modes(at, 640 / size, 12 * size, 0.55 * level)
    s.noise(at, 4, 1500, 6000, lambda t: (1 - t) ** 3, 0.25 * level)


def right_f():
    """Two pebbles that touch, then settle."""
    s = Sound(330, 51)
    s.air = 0.35
    pebble(s, 0, 1.0)
    pebble(s, 74, 0.86, 0.55)
    return s


def wrong_f():
    """A pebble that falls in the sand."""
    s = Sound(400, 52)
    s.air = 0.25
    s.glide(0, 620, 330, 14, 24, 1.0, 0.25)
    s.noise(0, 170, 700, 3200, lambda t: (1 - t) ** 2.5, 0.34)
    s.crackle(40, 190, 900, lambda t: (1 - t) ** 2, 0.25, 1200, 4500)
    return s


def medal_f():
    """Pebbles gathered one by one, a big one at the stop, then gravel."""
    s = Sound(1900, 53)
    s.air = 0.4
    for i, at in enumerate(TURNS):
        pebble(s, at, 1.05 - 0.08 * i, 0.42 + 0.06 * i)
    pebble(s, LANDS - 210, 0.95, 0.45)
    pebble(s, LANDS - 95, 0.9, 0.5)
    pebble(s, LANDS, 1.55, 1.0)
    for _ in range(26):
        t = s.random.random() ** 1.5
        pebble(
            s,
            LANDS + 110 + 720 * t,
            s.random.uniform(0.5, 0.85),
            s.random.uniform(0.05, 0.2) * (1 - 0.7 * t),
        )
    return s


# Family G: a dry gourd, hollow and warm. ----------------------------------

GOURD = [
    (1.00, 1.00, 1.00),
    (1.83, 0.55, 0.60),
    (2.67, 0.34, 0.42),
    (4.15, 0.18, 0.26),
    (6.30, 0.08, 0.16),
]


def gourd(s, at, freq, level=1.0, soft=0.0):
    """A fingertip on the gourd; [soft] is the palm of the hand."""
    s.modes(at, freq, 30 - 8 * soft, level, GOURD)
    s.glide(at, freq * 1.5, freq, 9, 16, 0.4 * level)
    s.noise(
        at, 8, 500, 3600 - 2200 * soft, lambda t: (1 - t) ** 3, 0.22 * level
    )


def right_g():
    """Two fingertips on a gourd."""
    s = Sound(380, 61)
    s.air = 0.45
    gourd(s, 0, 560, 0.7)
    gourd(s, 104, 690, 1.0)
    return s


def wrong_g():
    """The palm on a gourd."""
    s = Sound(360, 62)
    s.air = 0.35
    gourd(s, 0, 370, 1.0, 1.0)
    return s


def medal_g():
    """Fingertips at each turn, a full knock, then seeds that settle."""
    s = Sound(1900, 63)
    s.air = 0.5
    for i, at in enumerate(TURNS):
        gourd(s, at, 560 + 45 * i, 0.42 + 0.07 * i)
    gourd(s, LANDS - 200, 640, 0.5)
    gourd(s, LANDS, 430, 1.0)
    s.crackle(LANDS + 70, 760, 620, lambda t: (1 - t) ** 1.6, 0.5, 2200, 8000)
    return s


# Family H: a cork that pops. -----------------------------------------------


def cork(s, at, size=1.0, level=1.0, puff=0.2):
    """A small pop: the pitch jumps up, then stops at once."""
    s.glide(at, 330 / size, 980 / size, 7, 17 * size, level, 0.18)
    s.noise(at + 3, 34, 900, 5200, lambda t: (1 - t) ** 3, puff * level)


def right_h():
    """One soft pop."""
    s = Sound(280, 71)
    s.air = 0.45
    cork(s, 0)
    return s


def wrong_h():
    """The cork goes back in: a dull, falling pop."""
    s = Sound(340, 72)
    s.air = 0.3
    s.glide(0, 720, 360, 16, 28, 1.0, 0.22)
    s.noise(0, 30, 500, 1800, lambda t: (1 - t) ** 3, 0.2)
    return s


def medal_h():
    """Small pops at each turn, a big one at the stop, then confetti."""
    s = Sound(2000, 73)
    s.air = 0.5
    for i, at in enumerate(TURNS):
        cork(s, at, 0.95 - 0.07 * i, 0.4 + 0.06 * i, 0.1)
    cork(s, LANDS, 1.35, 1.0, 0.5)
    s.noise(LANDS + 6, 260, 1200, 6000, lambda t: (1 - t) ** 3, 0.22)
    for _ in range(30):
        t = s.random.random() ** 1.3
        cork(
            s,
            LANDS + 170 + 760 * t,
            s.random.uniform(0.34, 0.6),
            s.random.uniform(0.05, 0.17) * (1 - 0.7 * t),
            0.3,
        )
    return s


SOUNDS = {
    "juste-a": right_a,
    "juste-b": right_b,
    "juste-c": right_c,
    "juste-d": right_d,
    "juste-e": right_e,
    "juste-f": right_f,
    "juste-g": right_g,
    "juste-h": right_h,
    "faux-a": wrong_a,
    "faux-b": wrong_b,
    "faux-c": wrong_c,
    "faux-d": wrong_d,
    "faux-e": wrong_e,
    "faux-f": wrong_f,
    "faux-g": wrong_g,
    "faux-h": wrong_h,
    "medaille-a": medal_a,
    "medaille-b": medal_b,
    "medaille-c": medal_c,
    "medaille-d": medal_d,
    "medaille-e": medal_e,
    "medaille-f": medal_f,
    "medaille-g": medal_g,
    "medaille-h": medal_h,
}

# Loudness of each moment, in dB below full scale: a wrong answer is the
# softest. The versions of one moment are equally loud, for a fair choice.
LEVELS = {"juste": -21.0, "faux": -24.0, "medaille": -20.0}
PEAK = 0.70


def loudness(data):
    """Loudest 50 ms, as a phone speaker plays it (weak under 500 Hz)."""
    heard = biquad(data, "high", 500)
    size = RATE // 20
    best = 0.0
    for start in range(0, max(1, len(heard) - size), size // 4):
        part = heard[start : start + size]
        best = max(best, sum(v * v for v in part) / size)
    return 10 * math.log10(best + 1e-12)


def finish(sound, moment):
    sound.spread()
    sound.room()
    data = biquad(sound.data, "high", 110)
    gain = 10 ** ((LEVELS[moment] - loudness(data)) / 20)
    # A short peak above the limit is rounded, never cut.
    data = [PEAK * math.tanh(v * gain / PEAK) for v in data]
    tail = int(RATE * 0.02)
    for i in range(tail):
        data[-1 - i] *= i / tail
    return data


def main():
    folder = Path(sys.argv[1] if len(sys.argv) > 1 else "ecoute")
    folder.mkdir(parents=True, exist_ok=True)
    for name, make in SOUNDS.items():
        data = finish(make(), name.split("-")[0])
        with wave.open(str(folder / f"{name}.wav"), "wb") as out:
            out.setnchannels(1)
            out.setsampwidth(2)
            out.setframerate(RATE)
            out.writeframes(
                b"".join(struct.pack("<h", round(v * 32767)) for v in data)
            )
        print(f"{name}: {len(data) * 1000 // RATE} ms")


if __name__ == "__main__":
    main()
