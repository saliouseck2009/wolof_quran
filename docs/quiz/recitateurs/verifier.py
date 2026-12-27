#!/usr/bin/env python3
"""Checks that each file of a reciter holds its verse, from its first word to its
last one. Listens to the sources, before preparer.py trims and softens them.

  PY=../decoupe-wolof/modeles/venv/bin/python
  $PY verifier.py prouver basfar      are cut copies noticed? Run it for each voice
  $PY verifier.py voix basfar 1 36    writes work/basfar.json, prints the doubts
  $PY verifier.py voix basfar         the 114 surahs
  $PY verifier.py voix basfar 1/3     one part of three, in work/basfar.1.json: the
                                      parts can run at the same time
  $PY verifier.py milieu basfar 1/2   what is between the two ends of the long verses,
                                      in work/basfar.middle.1.json
  $PY verifier.py bilan basfar        puts the parts together, prints the doubts

Four checks, because none is enough alone:
  words   the first and last seconds are written down by a model and compared with
          the text. It knows the Quran by heart: it completes a word cut in half.
  middle  the same for the seconds in between, piece by piece.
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


def voice(name, surahs, target):
    texts, listener = verses(), Listener()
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


def middle(name, surahs, target):
    """{verse: [(second, likeness, what was written down)]}, the worst piece only."""
    texts, listener, out = verses(), Listener(), {}
    pieces = []

    def listen():
        order = sorted(pieces, key=lambda piece: len(piece[2]))
        for k in range(0, len(order), BATCH):
            group = order[k:k + BATCH]
            for (ref, second, _), said in zip(group, listener.batch([g[2] for g in group])):
                like = inside(bare(said), bare(texts[ref]))[0] if bare(said) else 0.0
                key = f"{ref[0]}:{ref[1]}"
                if key not in out or like < out[key][1]:
                    out[key] = [second, round(like, 2), said]
            if listener.device == "mps":
                import torch
                torch.mps.empty_cache()
        pieces.clear()
        target.write_text(json.dumps(out, ensure_ascii=False, indent=1))

    for ref in [r for r in texts if r[0] in surahs]:
        wave = sound(SOURCES / name / f"{ref[0]:03d}{ref[1]:03d}.mp3")
        for start in range((WINDOW - 2) * RATE, len(wave) - WINDOW * RATE, (WINDOW - 2) * RATE):
            pieces.append((ref, start // RATE, wave[start:start + WINDOW * RATE]))
        if len(pieces) >= 20 * BATCH:
            listen()
    listen()
    print(f"{len(out)} long verses", flush=True)


def report(name):
    """All the parts in work/<name>.json, with what only the whole voice tells."""
    texts, target = verses(), WORK / f"{name}.json"
    known = json.loads(target.read_text()) if target.exists() else {}
    for part in sorted(WORK.glob(f"{name}.[0-9]*.json")):
        known.update(json.loads(part.read_text()))
    between = {}
    for part in WORK.glob(f"{name}.middle.*.json"):
        between.update(json.loads(part.read_text()))
    # Seconds per letter: a wrong length has no other sign when the words are right.
    pace = {k: v["seconds"] / max(6, len(bare(texts[tuple(map(int, k.split(":")))])))
            for k, v in known.items()}
    usual = statistics.median(pace.values())
    for key, row in known.items():
        row["pace"] = round(pace[key] / usual, 2)
        row["doubts"] = [d for d in row["doubts"] if not d.startswith("unusual")]
        row["doubts"] = [d for d in row["doubts"] if not d.startswith("middle")]
        if key in between and between[key][1] < 0.6:
            second, like, _ = between[key]
            row["doubts"].append(f"middle not recognised at {second} s ({like:.2f})")
        if not 0.45 < row["pace"] < 2.6:
            row["doubts"].append(f"unusual length ({row['pace']} times the usual pace)")
    target.write_text(json.dumps(known, ensure_ascii=False, indent=1))
    doubtful = {k: v for k, v in known.items() if v["doubts"]}
    absent = [f"{s}:{a}" for s, a in texts if f"{s}:{a}" not in known]
    print(f"\n{len(known)} verses, {len(absent)} never listened to {absent[:10]}, "
          f"{len(doubtful)} to hear:")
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


def share(part, parts):
    """The surahs of one part, all the parts being as long as each other."""
    letters = {}
    for (surah, _), text in verses().items():
        letters[surah] = letters.get(surah, 0) + len(bare(text))
    loads = [[0, []] for _ in range(parts)]
    for surah in sorted(letters, key=letters.get, reverse=True):
        least = min(loads, key=lambda load: load[0])
        least[0] += letters[surah]
        least[1].append(surah)
    return sorted(loads[part - 1][1])


def main():
    if len(sys.argv) < 3 or sys.argv[1] not in ("voix", "prouver", "milieu", "bilan"):
        sys.exit(__doc__)
    what, name, *rest = sys.argv[1:]
    if what == "prouver":
        prove(name)
    elif what == "bilan":
        report(name)
    elif what == "milieu":
        part, parts = map(int, (rest or ["1/1"])[0].split("/"))
        middle(name, share(part, parts), WORK / f"{name}.middle.{part}.json")
    elif rest and "/" in rest[0]:
        part, parts = map(int, rest[0].split("/"))
        voice(name, share(part, parts), WORK / f"{name}.{part}.json")
    else:
        voice(name, [int(n) for n in rest] or range(1, 115), WORK / f"{name}.json")
        report(name)


if __name__ == "__main__":
    main()
