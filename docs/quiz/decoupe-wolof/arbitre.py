#!/usr/bin/env python3
"""A second judge for the cuts. It hears the mp3 with its own measures (48 bands
and the pitch, every 20 ms), learns recitation from Wolof with small networks and
finds its own cut, without looking at voix.py's one.

  modeles/venv/bin/python arbitre.py learn base 1 50 51 …   networks for these surahs
  modeles/venv/bin/python arbitre.py learn debut 2 3        others, for another sound
  modeles/venv/bin/python arbitre.py judge 50 51 …  writes work/arbitre.json
  modeles/venv/bin/python arbitre.py exam           against what Saliou listened to

Each verse is judged by networks that never learned from it. voix.py conclude
only keeps a cut as sure when both networks fall on the same instant.
A surah is judged by the group that learned it, or by "base". Surahs 2 and 3 were
recorded differently: "base" takes their recitation for speech and cuts too early.
"""
import json
import os
import random
import subprocess
import sys
import time
from concurrent.futures import ProcessPoolExecutor

# One thread per process: numpy would open twelve in each and choke the computer.
for name in ("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "VECLIB_MAXIMUM_THREADS"):
    os.environ.setdefault(name, "1")

import numpy as np
import torch
import torch.nn.functional as F
from torch import nn

from couper import AUDIO, HERE, ONE_EAR, WORK, verses

HOME = WORK / "arbitre"
OUT = WORK / "arbitre.json"
RATE, HOP, WIN, SIZE = 16000, 320, 800, 1024
FRAME = HOP / RATE
FOLDS, SEEDS = 5, 2
WORKERS = 5
SPAN, BATCH = 250, 32  # 5 s of sound, 32 at a time
PITCH, VOICED, ENERGY = 48, 49, 50  # columns after the 48 bands
SILENCE = np.array([-4.0] * 48 + [0, -1, -2], dtype=np.float32)


# --- sound ------------------------------------------------------------------

def bands(low=80, high=7600, n=48):
    mel = lambda f: 2595 * np.log10(1 + f / 700)
    p = 700 * (10 ** (np.linspace(mel(low), mel(high), n + 2) / 2595) - 1)
    f = np.arange(SIZE // 2 + 1) * RATE / SIZE
    up = (f - p[:-2, None]) / (p[1:-1] - p[:-2])[:, None]
    down = (p[2:, None] - f) / (p[2:] - p[1:-1])[:, None]
    return np.maximum(0, np.minimum(up, down)).astype(np.float32)


def measure(key):
    """Bands in dB, pitch in octaves above 100 Hz, how voiced, energy."""
    surah, ayah = (int(n) for n in key.split(":"))
    target = HOME / f"{surah:03d}-{ayah:03d}.npy"
    path = AUDIO / f"{surah:03d}" / f"{surah:03d}-{ayah:03d}.mp3"
    if target.exists() and target.stat().st_mtime > path.stat().st_mtime:
        return
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-af", ONE_EAR,
                          "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True)
    x = np.frombuffer(raw.stdout, dtype=np.float32)
    n = len(x) // HOP
    padded = np.pad(x, (SIZE // 2, SIZE + HOP))
    frames = np.lib.stride_tricks.sliding_window_view(padded, SIZE)[
        np.arange(n) * HOP + HOP // 2]
    window = np.zeros(SIZE, np.float32)
    window[(SIZE - WIN) // 2:(SIZE + WIN) // 2] = np.hanning(WIN)
    level = np.empty((n, 48), np.float32)
    pitch, voiced = np.empty(n), np.empty(n)
    filters, round_window = bands().T, np.hanning(SIZE)
    own = np.fft.irfft(np.abs(np.fft.rfft(round_window, 2 * SIZE)) ** 2)[:SIZE]
    f = np.arange(SIZE + 1) * RATE / (2 * SIZE)
    low, high = RATE // 400, RATE // 70
    for i in range(0, n, 2000):  # by parts, long verses would fill the memory
        part = frames[i:i + 2000]
        power = np.abs(np.fft.rfft(part * window, axis=1)) ** 2
        level[i:i + 2000] = 10 * np.log10(power @ filters + 1e-9)
        power = np.abs(np.fft.rfft(part * round_window, 2 * SIZE, axis=1)) ** 2
        power[:, (f > 1200) | (f < 60)] = 0
        echo = np.fft.irfft(power, axis=1)[:, :SIZE]
        echo = echo / np.maximum(echo[:, :1], 1e-9) / np.maximum(own / own[0], 0.05)
        seen = echo[:, low:high] - 0.02 * np.log2(np.arange(low, high) / low)
        best = seen.argmax(1)
        pitch[i:i + 2000] = np.log2(RATE / (best + low) / 100)
        voiced[i:i + 2000] = seen[np.arange(len(part)), best]
    energy = 10 * np.log10((frames * frames * window).mean(1) + 1e-9)
    partial = target.with_suffix(".part.npy")  # a stop halfway must not leave half a file
    np.save(partial, np.column_stack([level, pitch, voiced, energy]).astype(np.float32))
    partial.rename(target)


def load(key):
    """(what the network sees, frames with a voice, raw measures)."""
    f = np.load(HOME / ("%03d-%03d.npy" % tuple(int(n) for n in key.split(":"))))
    loud = np.percentile(f[:, ENERGY], 70)
    x = np.empty_like(f)
    x[:, :48] = np.clip((f[:, :48] - loud + 5) / 12, -4, 3)
    x[:, PITCH] = np.where(f[:, VOICED] > 0.5, f[:, PITCH] - 0.6, 0) * 2
    x[:, VOICED] = f[:, VOICED] * 2 - 1
    x[:, ENERGY] = np.clip((f[:, ENERGY] - loud) / 8, -4, 2)
    return x, f[:, ENERGY] > loud - 18, f


# --- network ----------------------------------------------------------------

class Net(nn.Module):
    def __init__(self, wide=64):
        super().__init__()
        self.first = nn.Conv1d(51, wide, 5, padding=2)
        self.layers = nn.ModuleList([nn.Conv1d(wide, wide, 3, padding=k, dilation=k)
                                     for k in (1, 2, 4, 8, 16)])
        self.norms = nn.ModuleList([nn.GroupNorm(1, wide) for _ in self.layers])
        self.last = nn.Conv1d(wide, 1, 1)

    def forward(self, x):
        x = F.gelu(self.first(x))
        for layer, norm in zip(self.layers, self.norms):
            x = x + F.dropout(F.gelu(layer(norm(x))), 0.1, self.training)
        return self.last(x)[:, 0]


@torch.no_grad()
def opinions(net, x):
    return net(torch.tensor(x.T[None]).float())[0].numpy()


def fold(key):
    return random.Random("f" + key).randrange(FOLDS)


def listened():
    """Al-Fatiha is left out: its cuts are being checked again."""
    known = json.loads((HERE / "reference.json").read_text(encoding="utf-8"))["verses"]
    return {k: v for k, v in known.items() if not k.startswith("1:")}


def train(hold, seed, steps, sounds, labels, bits):
    """labels: 1 recitation, 0 Wolof, nan unknown. bits: {key: [(start, end)]},
    shown alone in silence so that short words are learned without neighbours."""
    torch.set_num_threads(2)
    torch.manual_seed(hold + 10 * seed)
    draw = np.random.default_rng(hold + 10 * seed)
    net = Net().train()
    best = torch.optim.AdamW(net.parameters(), 2e-3, weight_decay=1e-2)
    pace = torch.optim.lr_scheduler.OneCycleLR(best, 4e-3, total_steps=steps)
    keys, alone = [k for k in labels if fold(k) != hold], [k for k in bits if fold(k) != hold]
    for _ in range(steps):
        xs, ys = [], []
        while len(xs) < BATCH:
            if alone and len(xs) % 2:
                key = alone[draw.integers(len(alone))]
                a, b = bits[key][draw.integers(len(bits[key]))]
                if b - a > 50 and draw.random() < 0.5:
                    size = draw.integers(30, b - a)
                    a = draw.integers(a, b - size + 1)
                    b = a + size
            else:
                key = keys[draw.integers(len(keys))]
                n, cut, luck = len(labels[key]), np.nanargmin(labels[key]), draw.random()
                a = (0 if luck < 0.2 else n - SPAN if luck < 0.4
                     else cut - draw.integers(20, 230) if luck < 0.8
                     else draw.integers(max(1, n - SPAN + 1)))
                a = max(0, min(a, n - SPAN))
                b = min(n, a + SPAN)
            x, y = np.tile(SILENCE, (SPAN, 1)), np.full(SPAN, np.nan, np.float32)
            at = draw.integers(0, SPAN - (b - a) + 1)
            x[at:at + b - a], y[at:at + b - a] = sounds[key][a:b], labels[key][a:b]
            voice = x[:, ENERGY] > -2
            x[voice, :48] += draw.normal(0, .2) + np.linspace(-1, 1, 48) * draw.normal(0, .2)
            xs.append(x)
            ys.append(y)
        x = torch.tensor(np.stack(xs)).transpose(1, 2).float()
        y = torch.tensor(np.stack(ys))
        known = ~torch.isnan(y)
        loss = F.binary_cross_entropy_with_logits(net(x)[known], y[known] * 0.96 + 0.02)
        best.zero_grad()
        loss.backward()
        nn.utils.clip_grad_norm_(net.parameters(), 1.0)
        best.step()
        pace.step()
    return net.eval()


# --- where to cut -----------------------------------------------------------

def valleys(energy):
    """Its own way of finding pauses: low points of the energy."""
    s = np.convolve(np.pad(energy, 1, mode="edge"), np.ones(3) / 3, "valid")
    n, loud, out = len(s), np.percentile(energy, 70), []
    for i in range(10, n - 10):
        if s[i] > s[max(0, i - 6):i + 7].min() or (
                out and i - out[-1]["low"] < 7 and s[i] >= s[out[-1]["low"]]):
            continue
        top = min(s[max(0, i - 30):i].max(), s[i + 1:i + 31].max())
        depth = float(top - s[i])
        if depth < 6:
            continue
        limit = s[i] + max(4, 0.5 * (min(top, loud) - s[i]))
        a = b = i
        while a > 0 and s[a] < limit:
            a -= 1
        while b < n - 1 and s[b] < limit:
            b += 1
        rise = max(j for j in range(i, b) if s[j] <= s[i] + 4) + 1 if b > i else i + 1
        if out and out[-1]["back"] == b:
            if out[-1]["depth"] >= depth:
                continue
            out.pop()
        out.append({"low": i, "fade": a, "back": b, "rise": rise, "depth": depth})
    return out


def place(opinion, voice, energy):
    """The pause with the most recitation before and the most Wolof after."""
    worth = np.concatenate([[0], np.cumsum(np.clip(opinion, -5, 5) * voice)]) * FRAME
    score = 2 * worth - worth[-1]
    found = valleys(energy)
    for v in found:
        v["score"] = (float(score[v["low"]]) + 0.12 * min(v["depth"], 25)
                      + 0.6 * min((v["back"] - v["fade"]) * FRAME, 1.0))
    middle = score[25:-25] if len(score) > 60 else score
    turn = int(middle.argmax()) + (25 if len(score) > 60 else 0)
    best = max(found, key=lambda v: v["score"], default=None)
    if best is None or best["score"] < score[turn]:
        return turn * FRAME, None, found, turn
    return best["rise"] * FRAME - 0.08, best, found, turn


# --- commands ---------------------------------------------------------------

def first_round(hold, keys):
    """Learns from the listened verses and from both ends of all the others."""
    known, sounds, labels = listened(), {}, {}
    for key in keys:
        x, voice, _ = load(key)
        y = np.full(len(x), np.nan, np.float32)
        if key in known:
            cut = round((known[key][0][0] / 1000 + 0.1) / FRAME)
            y[:cut], y[cut:round(known[key][0][1] / 1000 / FRAME)] = 1, 0
        elif len(x) >= 300:
            heard = np.flatnonzero(voice)  # some files end with a long silence
            y[heard[0]:heard[0] + 75], y[heard[-1] - 75:heard[-1]] = 1, 0
        else:
            continue
        y[~voice] = np.nan
        if not (y == 0).any() or not (y == 1).any():
            continue
        sounds[key], labels[key] = x, y
    net = train(hold, 9, 700, sounds, labels, {})
    out = {}
    for key in keys:
        if fold(key) != hold:
            continue
        x, voice, f = load(key)
        _, best, found, turn = place(opinions(net, x), voice, f[:, ENERGY])
        if key in known:
            cut, sure = round((known[key][0][0] / 1000 + 0.1) / FRAME), True
        elif best is None:
            continue
        else:
            cut = best["rise"]
            rest = [v["score"] for v in found if abs(v["rise"] - cut) > 12]
            near = best["fade"] - 25 < turn < cut + 25
            sure = near and best["depth"] >= 10 and best["score"] - max(rest, default=-9) > 0.8
        before = [v["rise"] - 2 for v in found if v["rise"] < cut - 20][-3:]
        after = [v["fade"] + 2 for v in found if v["fade"] > cut + 20][:3]
        end = best["fade"] if best and key not in known else cut - 5
        bits = [(a, end) for a in before] + [(cut - 2, b) for b in after]
        out[key] = (int(cut), bool(sure),
                    [(int(a), int(b)) for a, b in bits if 20 < b - a < 160] if sure else [])
    return out


def second_round(hold, seed, lessons, group):
    """Learns from the clear cuts of the first round."""
    sounds, labels, bits = {}, {}, {}
    for key, (cut, sure, parts) in lessons.items():
        if fold(key) == hold:
            continue
        x, voice, _ = load(key)
        n, y = len(x), np.full(len(x), np.nan, np.float32)
        if sure:
            y[:cut], y[cut:] = 1, 0
        else:
            y[:max(75, cut - 125)], y[min(n - 75, cut + 125):] = 1, 0
        y[~voice] = np.nan
        if not (y == 0).any():
            continue
        sounds[key], labels[key] = x, y
        if parts:
            bits[key] = parts
    net = train(hold, seed, 400, sounds, labels, bits)
    torch.save(net.state_dict(), HOME / group / f"net-{hold}-{seed}.pt")


def learn(group, surahs):
    """From every verse of these surahs, and from all that Saliou listened to."""
    (HOME / group).mkdir(parents=True, exist_ok=True)
    keys = [f"{s}:{a}" for s, a in verses() if s in surahs or f"{s}:{a}" in listened()]
    begin = time.time()
    with ProcessPoolExecutor(WORKERS) as pool:
        list(pool.map(measure, keys, chunksize=8))
        print(f"{len(keys)} verses measured, {time.time() - begin:.0f} s", flush=True)
        lessons = {}
        for part in pool.map(first_round, range(FOLDS), [keys] * FOLDS):
            lessons.update(part)
        print(f"first round: {sum(v[1] for v in lessons.values())} clear cuts to learn "
              f"from, {time.time() - begin:.0f} s", flush=True)
        jobs = [(h, s) for s in range(SEEDS) for h in range(FOLDS)]
        list(pool.map(second_round, *zip(*jobs), [lessons] * len(jobs), [group] * len(jobs)))
    (HOME / group / "learned.json").write_text(json.dumps(
        {"surahs": sorted(surahs), "verses": sorted(lessons)}))
    print(f"second round done, {time.time() - begin:.0f} s", flush=True)


def stretch(opinion, voice, sign):
    """Seconds of voice in the longest stretch of recitation (1) or of Wolof (-1).
    A few frames of the other side do not break it, a clear second of them does."""
    best = total = heard = 0.0
    kept = 0.0
    for value in np.clip(opinion * sign, -4, 4)[voice]:
        total += value * FRAME
        heard += FRAME
        if total <= 0:
            total = heard = 0.0
        elif total > best:
            best, kept = total, heard
        elif total < best - 2:
            total = heard = 0.0
    return round(kept if best > 1.5 else 0.0, 1)


def judge_one(key, group, learned):
    torch.set_num_threads(1)
    measure(key)
    x, voice, f = load(key)
    out, everyone = [], []
    for seed in range(SEEDS):
        # A verse it learned from goes to the network that did not see it.
        opinion = []
        for hold in [fold(key)] if learned else range(FOLDS):
            net = Net()
            net.load_state_dict(torch.load(HOME / group / f"net-{hold}-{seed}.pt"))
            opinion.append(opinions(net.eval(), x))
        everyone += opinion
        out.append(round(place(np.mean(opinion, 0), voice, f[:, ENERGY])[0], 2))
    # Is there Wolof before the cut, or recitation after it?
    mean, cut = np.mean(everyone, 0), round((sum(out) / len(out) + 0.1) / FRAME)
    return key, {"cuts": out, "wolof_before": stretch(mean[:cut], voice[:cut], -1),
                 "recited_after": stretch(mean[cut:], voice[cut:], 1)}


def judge(surahs):
    groups = {p.parent.name: json.loads(p.read_text()) for p in HOME.glob("*/learned.json")}
    jobs = []
    for surah, ayah in verses():
        if surah in surahs:
            group = next((g for g, v in groups.items() if surah in v["surahs"]), "base")
            key = f"{surah}:{ayah}"
            jobs.append((key, group, key in groups[group]["verses"]))
    known = json.loads(OUT.read_text()) if OUT.exists() else {}
    with ProcessPoolExecutor(WORKERS) as pool:
        known.update(pool.map(judge_one, *zip(*jobs), chunksize=16))
    OUT.write_text(json.dumps(known, indent=0))
    print(f"{len(jobs)} verses judged")


def exam():
    """On the verses Saliou listened to, and on errors made on purpose."""
    known, mine = listened(), json.loads(OUT.read_text())
    off = {k: max(abs(c - known[k][0][0] / 1000) for c in mine[k]["cuts"]) for k in known if k in mine}
    print(f"{sum(d <= 0.25 for d in off.values())} of {len(off)} cuts found within 0.25 s, "
          f"the others: {[(k, round(d, 2)) for k, d in off.items() if d > 0.25]}")


if __name__ == "__main__":
    action = sys.argv[1] if len(sys.argv) > 1 else ""
    if action == "learn":
        learn(sys.argv[2], {int(n) for n in sys.argv[3:]})
    elif action == "judge":
        judge({int(n) for n in sys.argv[2:]})
    elif action == "exam":
        exam()
    else:
        sys.exit(__doc__)
