#!/usr/bin/env python3
"""Checks that each file of a reciter holds its verse, from its first word to its
last one. Listens to the sources, before preparer.py trims and softens them.

  PY=../decoupe-wolof/modeles/venv/bin/python
  $PY verifier.py prouver basfar      are cut copies noticed? Run it for each voice
  $PY verifier.py voix basfar 1 36    writes work/basfar.json, prints the doubts
  $PY verifier.py voix basfar         the 114 surahs

Three checks, because none is enough alone:
  words   the first and last seconds are written down by a model and compared with
          the text. It knows the Quran by heart: it completes a word cut in half.
  end     a voice dies away. A sound still loud at its last instant was cut.
  length  seconds per letter, against the other verses of the reciter.
It proves nothing about how well a verse is recited: a person listens to that.
"""
import json
import statistics
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import numpy as np

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "decoupe-wolof"))
from couper import verses  # noqa: E402
from reconnaitre import RATE, Listener, bare, inside  # noqa: E402

SOURCES, WORK = HERE / "sources", HERE / "work"
WINDOW = 12  # seconds listened to at each end
BATCH = 24
FADE = 20.0  # dB: a natural end is lower than the voice by more than this
STEP = int(0.05 * RATE)


def sound(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-ac", "1",
                          "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True)
    return np.frombuffer(raw.stdout, dtype=np.float32)


def fall(wave):
    """How far below the voice the last instant is, in dB."""
    def level(part):
        return 10 * np.log10(np.mean(part ** 2) + 1e-10)
    levels = [level(wave[i:i + STEP]) for i in range(0, len(wave) - STEP, STEP)]
    return float(np.percentile(levels, 80) - level(wave[-STEP:]))


def judge(said_first, said_last, ref, texts):
    """The doubts about one verse, in words."""
    surah, ayah = ref
    whole, first, last = bare(texts[ref]), bare(said_first), bare(said_last)
    doubts = []
    basmala = bare(texts[1, 1])
    if ayah == 1 and surah != 1 and inside(basmala, first[:len(basmala) + 3])[0] > 0.8 \
            and inside(basmala, whole)[0] < 0.8:
        doubts.append("begins with the basmala")
    piece = first[:60]
    own = inside(piece, whole)[0]
    others = {a: inside(piece, bare(t))[0] for (s, a), t in texts.items()
              if s == surah and a != ayah}
    best = max(others, key=others.get, default=None)
    if best and others[best] > own + 0.2 and others[best] >= 0.55:
        doubts.append(f"sounds like verse {best}")
    elif own < 0.6:
        doubts.append(f"beginning not recognised ({own:.2f})")
    late = len(whole) - inside(first[::-1], whole[::-1])[1]
    if late > 2:
        doubts.append(f"{late} letters missing at the beginning")
    like, end = inside(last, whole)
    if like < 0.6:
        doubts.append(f"end not recognised ({like:.2f})")
    elif len(whole) - end > 1:
        doubts.append(f"{len(whole) - end} letters missing at the end")
    return doubts


def examine(items, listener, texts):
    """items: [(name, ref, wave)]. {name: {"seconds", "fall", "doubts"}}"""
    clips = [c for _, _, w in items for c in (w[:WINDOW * RATE], w[-WINDOW * RATE:])]
    order, said = sorted(range(len(clips)), key=lambda i: len(clips[i])), {}
    for k in range(0, len(order), BATCH):
        group = order[k:k + BATCH]
        said.update(zip(group, listener.batch([clips[i] for i in group])))
        if listener.device == "mps":
            import torch
            torch.mps.empty_cache()
    out = {}
    for i, (name, ref, wave) in enumerate(items):
        doubts, down = judge(said[2 * i], said[2 * i + 1], ref, texts), fall(wave)
        if down < FADE:
            doubts.append(f"stops suddenly ({down:.0f} dB)")
        out[name] = {"seconds": round(len(wave) / RATE, 2), "fall": round(down, 1),
                     "doubts": doubts, "said": [said[2 * i], said[2 * i + 1]]}
    return out


def voice(name, surahs):
    texts, listener = verses(), Listener()
    target = WORK / f"{name}.json"
    WORK.mkdir(exist_ok=True)
    known = json.loads(target.read_text()) if target.exists() else {}
    for surah in surahs:
        begin = time.time()
        refs = [r for r in texts if r[0] == surah]
        paths = {r: SOURCES / name / f"{r[0]:03d}{r[1]:03d}.mp3" for r in refs}
        here = [r for r in refs if paths[r].exists()]
        with ThreadPoolExecutor(4) as pool:
            waves = list(pool.map(lambda r: sound(paths[r]), here))
        known.update(examine([(f"{s}:{a}", (s, a), w)
                              for (s, a), w in zip(here, waves)], listener, texts))
        target.write_text(json.dumps(known, ensure_ascii=False, indent=1))
        absent = len(refs) - len(here)
        print(f"{surah}: {len(here)} verses, {time.time() - begin:.0f} s"
              + (f", {absent} files absent" if absent else ""), flush=True)
    # Seconds per letter: a wrong length has no other sign when the words are right.
    pace = {k: v["seconds"] / max(6, len(bare(texts[tuple(map(int, k.split(":")))])))
            for k, v in known.items()}
    middle = statistics.median(pace.values())
    for key, row in known.items():
        row["pace"] = round(pace[key] / middle, 2)
        row["doubts"] = [d for d in row["doubts"] if not d.startswith("unusual")]
        if not 0.45 < row["pace"] < 2.6:
            row["doubts"].append(f"unusual length ({row['pace']} times the usual pace)")
    target.write_text(json.dumps(known, ensure_ascii=False, indent=1))
    doubtful = {k: v for k, v in known.items() if v["doubts"]}
    print(f"\n{len(known)} verses, {len(doubtful)} to hear:")
    for key, row in doubtful.items():
        print(f"  {key}: " + "; ".join(row["doubts"]))


def prove(name):
    """Cut copies, in memory only: each must raise a doubt, and the whole one none."""
    texts, listener = verses(), Listener()
    items, expected = [], {}
    for ref in ((2, 282), (112, 2), (67, 1), (1, 2)):
        wave = sound(SOURCES / name / f"{ref[0]:03d}{ref[1]:03d}.mp3")
        levels = [np.mean(wave[i:i + STEP] ** 2) for i in range(0, len(wave) - STEP, STEP)]
        loud = np.nonzero(np.array(levels) > np.percentile(levels, 80) / 300)[0]
        end = int(loud[-1] + 1) * STEP  # where the voice ends
        cuts = {"whole": 0, "half of the last word": 0.7, "last word": 2.0}
        if ref == (2, 282):
            cuts["last 10 seconds"] = 10
        for title, seconds in cuts.items():
            if end / RATE - seconds < 1:
                continue
            key = f"{ref[0]}:{ref[1]} {title}"
            items.append((key, ref, wave if not seconds
                          else wave[:end - int(seconds * RATE)]))
            expected[key] = bool(seconds)
    wrong = 0
    for key, row in examine(items, listener, texts).items():
        right = bool(row["doubts"]) == expected[key]
        wrong += not right
        print(("ok     " if right else "WRONG  ") + key + ": "
              + ("; ".join(row["doubts"]) or "nothing to say"))
    sys.exit(f"{wrong} wrong" if wrong else 0)


if __name__ == "__main__":
    if len(sys.argv) < 3 or sys.argv[1] not in ("voix", "prouver"):
        sys.exit(__doc__)
    if sys.argv[1] == "prouver":
        prove(sys.argv[2])
    else:
        voice(sys.argv[2], [int(n) for n in sys.argv[3:]] or range(1, 115))
