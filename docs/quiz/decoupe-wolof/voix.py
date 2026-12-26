#!/usr/bin/env python3
"""Decides where the Wolof starts, from clues that must agree.

  1. the pause: the voice fades, then comes back sharply;
  2. the length: how long the recitation of this text should last;
  3. the voice: a small classifier tells recitation from ordinary speech;
  4. the words: reconnaitre.py finds the verse before the cut, and not after;
  5. a second judge: arbitre.py finds the same cut with its own measures.

The classifier teaches itself: the first cuts come from clues 1 and 2, it learns
the two voices from them, then it helps to choose better cuts. A verse is never
judged by a classifier that learned from that same verse.

Needs only Python 3 and ffmpeg, except for clues 4 and 5. Run couper.py fetch first.

  voix.py decide 1 78 79 …   clues 1 to 3, writes work/voix.json
  (then reconnaitre.py 1 78 79 … and arbitre.py judge 1 78 79 …, clues 4 and 5)
  voix.py conclude           crosses them, writes debuts-wolof.json
  voix.py borrow             tries the second judge's cut where ours is refused
                             (then reconnaitre.py again, and conclude)
  voix.py check              compares with reference.json, and checks the file
"""
import argparse
import json
import math
import random
import re
import statistics
import subprocess
from concurrent.futures import ProcessPoolExecutor, ThreadPoolExecutor

from couper import AUDIO, HERE, KEPT, NAME, WORK, run, verses

RATE, HOP = 16000, 0.02  # one measure every 20 ms
WIDE = (120, 5000)  # the voice as a whole, used for the pauses
BANDS = [(100, 220), (220, 340), (340, 500), (500, 750), (750, 1100),
         (1100, 1600), (1600, 2300), (2300, 3300), (3300, 4800), (4800, 7500)]
STEP = 10  # the classifier gives one opinion every 10 measures, 0.2 s
SPAN = 30  # from what it hears 0.6 s before and after
VOICED = 0.4  # share of voice below which a window says nothing
FOLDS = 5
PACE = [0.65, 0.23, 1.07]  # seconds: fixed, per letter, per long madd
SURE_MARGIN = 10  # every known mistake of the method has a margin under 9.1
CLOSE = 0.5  # seconds looked at on both sides of the cut
SAME = 0.15  # seconds between this cut and the second judge's, to trust it alone
SHORTEST = 1000  # ms; the shortest Wolof heard lasts 1.6 s, less is only silence
KEPT_KINDS = ("sure", "likely", "borrowed")  # each was sampled and judged good by ear
MIDDLE = "wolof possible au milieu de la récitation"
INCOMPLETE = "récitation incomplète avant la coupe"
LEAD = 0.5  # how far the best pause must be ahead of the next one
CERTAIN = 1.0  # opinion on the bits of sound on both sides, 3 at most
PURE = 0.6  # both sides of the cut must be at least this pure
OUTPUT = HERE / "debuts-wolof.json"
STATE = WORK / "voix.json"
ARBITRE = WORK / "arbitre.json"  # the cuts found by arbitre.py


# --- measures ---------------------------------------------------------------

def measure(path):
    """Loudness curves of one file, in dB: the whole voice, then each band."""
    cache = WORK / "bandes" / f"{path.stem}.json"
    size = path.stat().st_size
    if cache.exists():
        known = json.loads(cache.read_text())
        if known["bytes"] == size:
            return
    filters = [f"highpass=f={WIDE[0]}:p=2,lowpass=f={WIDE[1]}:p=2"]
    filters += [f"highpass=f={a}:p=2,highpass=f={a}:p=2,"
                f"lowpass=f={b}:p=2,lowpass=f={b}:p=2" for a, b in BANDS]
    count = len(filters)
    graph = f"[0:a]aresample={RATE},asplit={count}"
    graph += "".join(f"[i{k}]" for k in range(count))
    outputs, parts = [], []
    for k, chain in enumerate(filters):
        part = cache.parent / f"{path.stem}.{k}"
        parts.append(part)
        graph += (f";[i{k}]{chain},asetnsamples=n={int(RATE * HOP)}:p=0,"
                  "astats=metadata=1:reset=1:measure_perchannel=none:"
                  "measure_overall=RMS_level,ametadata=print:"
                  f"key=lavfi.astats.Overall.RMS_level:file='{part}'[o{k}]")
        outputs += ["-map", f"[o{k}]", "-f", "null", "-"]
    run("ffmpeg", "-v", "error", "-i", str(path), "-filter_complex", graph, *outputs)
    curves = []
    for part in parts:
        values = re.findall(r"RMS_level=(\S+)", part.read_text())
        curves.append([-90.0 if v in ("-inf", "nan") else round(max(-90.0, float(v)), 1)
                       for v in values])
        part.unlink()
    cache.write_text(json.dumps({"bytes": size, "curves": curves}))


def running(values):
    total = [0.0]
    for v in values:
        total.append(total[-1] + v)
    return total


def windows(curves, spans):
    """What the classifier hears: (features, share of voice) every 0.2 s, then
    the same for each span alone, with nothing of its neighbours."""
    n = len(curves[0])
    bands = [[max(v, -65.0) for v in c] for c in curves]
    total = [10 * math.log10(sum(10 ** (b[i] / 10) for b in bands)) for i in range(n)]
    loud = sorted(total)[int(0.7 * n)]
    voice = [1.0 if t > loud - 14 else 0.0 for t in total]
    sums = [running([(b[i] - total[i]) * voice[i] for i in range(n)]) for b in bands]
    # How much each band moves in 40 ms and in 120 ms: a held note barely moves.
    for lag in (2, 6):
        sums += [running([min(20.0, abs(b[min(n - 1, i + lag)] - b[i])) * voice[i]
                          for i in range(n)]) for b in bands]
    level = running([t * v for t, v in zip(total, voice)])
    square = running([t * t * v for t, v in zip(total, voice)])
    heard = running(voice)

    def hear(a, b, lags=(0, 0, 0)):
        k = heard[b] - heard[a]
        share = k / (b - a)
        k = max(k, 1.0)
        mean = (level[b] - level[a]) / k
        spread = math.sqrt(max(0.0, (square[b] - square[a]) / k - mean * mean))
        row = [mean - loud, spread, share * 10]
        for i, s in enumerate(sums):  # a movement must also end inside the span
            end = max(a + 1, b - lags[i // len(bands)])
            row.append((s[end] - s[a]) / max(1.0, heard[end] - heard[a]))
        return row, share

    rows, shares = map(list, zip(*(hear(max(0, c - SPAN), min(n, c + SPAN))
                                   for c in range(0, n, STEP))))
    alone = [hear(a, b, (0, 2, 6)) for a, b in spans]
    # Compared with the rest of the same file, so the recording matters less.
    good = [r for r, s in zip(rows, shares) if s >= VOICED] or rows
    for i in range(len(rows[0])):
        column = [r[i] for r in good]
        mean, spread = statistics.fmean(column), statistics.pstdev(column) + 0.3
        for r in rows + [r for r, _ in alone]:
            r[i] = max(-4.0, min(4.0, (r[i] - mean) / spread))
    return rows, shares, alone


CLEAR = ((9, 0.16, 0.25), (6, 0.12, 0.25))  # dB, shortest, seconds apart
FINE = CLEAR + ((5, 0.06, 0.2),)


def dips(curve, levels=CLEAR):
    """Every place where the voice fades and comes back."""
    n = len(curve)
    smooth = [statistics.fmean(curve[max(0, i - 2):i + 3]) for i in range(n)]
    loud = sorted(smooth)[int(0.7 * n)]
    found = []
    for drop, shortest, apart in levels:
        i = 0
        while i < n:
            if smooth[i] >= loud - drop:
                i += 1
                continue
            j = i
            while j < n and smooth[j] < loud - drop:
                j += 1
            if i > 5 and j < n - 10 and (j - i) * HOP >= shortest:
                if all(abs(j * HOP - d["back"]) >= apart for d in found):
                    found.append({"fade": i * HOP, "back": j * HOP,
                                  "length": (j - i) * HOP,
                                  "depth": loud - min(smooth[i:j])})
            i = j
    return sorted(found, key=lambda d: d["back"])


def first_sound(curves, dip):
    """The instant the voice comes back. Hissing sounds rise in the high band
    before the rest, so the earliest of the two rises wins."""
    a, b = int(dip["fade"] / HOP), int(dip["back"] / HOP) + 2
    rises = []
    for curve in (curves[0], curves[len(BANDS)]):
        part = curve[a:b]
        floor = min(part)
        rises.append((a + max(i for i, v in enumerate(part) if v <= floor + 5) + 1) * HOP)
    sound = max(dip["back"] - 0.35, min(dip["back"], *rises))
    if dip["length"] >= 0.3:
        return sound
    # A tight pause: never go back before the recitation has died out.
    part = curves[0][a:b]
    quiet = next(i for i, v in enumerate(part) if v <= min(part) + 3)
    return max(sound, (a + quiet) * HOP + KEPT)


def text_units(text):
    letters = len(re.sub("[^\u0621-\u064a\u0671]", "", text)) + text.count("\u0651")
    return [1.0, letters, text.count("\u0653")]


def prepare(job):
    surah, ayah, text = job
    path = AUDIO / f"{surah:03d}" / f"{surah:03d}-{ayah:03d}.mp3"
    known = json.loads((WORK / "bandes" / f"{path.stem}.json").read_text())
    n = min(len(c) for c in known["curves"])
    curves = [c[:n] for c in known["curves"]]
    found, fine = dips(curves[0]), dips(curves[0], FINE)
    edges = [0] + [round(e / HOP) for d in fine for e in (d["fade"], d["back"])] + [n]
    spans = [(a, max(a + 1, b)) for a, b in zip(edges[::2], edges[1::2])]
    # The half second on each side of a pause, inside its own bit of sound.
    half = round(CLOSE / HOP)
    tails = [(max(a, b - half), b) for a, b in spans]
    heads = [(a, min(b, a + half)) for a, b in spans]
    rows, shares, alone = windows(curves[1:], spans + tails + heads)
    alone, tails, heads = (alone[i:i + len(spans)] for i in range(0, 3 * len(spans), len(spans)))
    for d in found + fine:
        d["cut"] = round(first_sound(curves, d) - KEPT, 3)
    probe = run("ffprobe", "-v", "error", "-show_entries", "format=duration",
                "-of", "csv=p=0", str(path))
    return {"surah": surah, "ayah": ayah, "bytes": known["bytes"],
            "length": float(probe.stdout), "units": text_units(text),
            "rows": rows, "shares": shares, "dips": found, "opinion": None,
            "fine": fine, "bits": [{"start": a * HOP, "end": b * HOP, "row": r,
                                    "voiced": s * (b - a) * HOP,
                                    "tail": tail[0], "head": head[0]}
                                   for (a, b), (r, s), tail, head
                                   in zip(spans, alone, tails, heads)]}


# --- small maths ------------------------------------------------------------

def solve(matrix, target):
    n = len(target)
    m = [row[:] + [t] for row, t in zip(matrix, target)]
    for i in range(n):
        p = max(range(i, n), key=lambda r: abs(m[r][i]))
        m[i], m[p] = m[p], m[i]
        for r in range(n):
            if r != i:
                f = m[r][i] / m[i][i]
                m[r] = [x - f * y for x, y in zip(m[r], m[i])]
    return [m[i][n] / m[i][i] for i in range(n)]


def fit_pace(cases, prior, weight):
    """Seconds per letter from (units, seconds, trust), pulled towards prior."""
    k = range(len(prior))
    a = [[sum(w * x[i] * x[j] for x, _, w in cases) + (weight if i == j else 0)
          for j in k] for i in k]
    b = [sum(w * x[i] * y for x, y, w in cases) + weight * prior[i] for i in k]
    return solve(a, b)


def chance(weights, row):
    """How likely this window is recitation."""
    s = weights[-1] + sum(w * x for w, x in zip(weights, row))
    return 1 / (1 + math.exp(-max(-30.0, min(30.0, s))))


def learn(job):
    """Logistic regression, pulled towards the weights it starts from."""
    examples, start, turns, pull = job
    if len(examples) < 40:
        return start
    start = start or [0.0] * (len(examples[0][0]) + 1)
    weights, n = start[:], len(examples)
    for _ in range(turns):
        slope = [0.0] * len(weights)
        for row, recited in examples:
            miss = chance(weights, row) - recited
            for i, x in enumerate(row):
                slope[i] += miss * x
            slope[-1] += miss
        weights = [w - 0.4 * (s / n + pull * (w - o))
                   for w, s, o in zip(weights, slope, start)]
    return weights


# --- choosing the cut -------------------------------------------------------

def judge(v, weights):
    v["opinion"] = []
    for row, share in zip(v["rows"], v["shares"]):
        p = 0.5 + (chance(weights, row) - 0.5) * min(1.0, share / VOICED)
        v["opinion"].append(max(-3.0, min(3.0, math.log((p + 1e-4) / (1 - p + 1e-4)))))
    v["sum"] = running([0.3 * o for o in v["opinion"]])


def recited(v, start, end):
    """Above zero when this stretch sounds like recitation."""
    if not v["opinion"]:
        return 0.0
    last = len(v["opinion"])
    a, b = (max(0, min(last, round(t / (STEP * HOP)))) for t in (start, end))
    return v["sum"][b] - v["sum"][a]


def around(v, start, end):
    a, b = round(max(0.0, start) / (STEP * HOP)), round(end / (STEP * HOP))
    kept = [o for o, s in zip(v["opinion"][a:b], v["shares"][a:b]) if s >= VOICED]
    return statistics.fmean(kept) if kept else 0.0


def pause_score(d):
    return min(d["length"], 0.8) * 6 + min(d["depth"], 35) / 8 - 4


def turning(v):
    """Where the voice turns if pauses are ignored, and how pure both sides are:
    1 when every opinion before is recitation and every one after is speech."""
    s, n = v["sum"], len(v["opinion"])
    k = max(range(1, n), key=lambda i: 2 * s[i] - s[n])
    return k * STEP * HOP, (2 * s[k] - s[n]) / (0.9 * n)


def gap(v, d):
    """How far the recitation is from its expected length, 0 is perfect."""
    return (d["fade"] - v["expected"]) / (0.5 + 0.12 * v["expected"])


def ranking(v, voice=True, pace=True):
    scored = []
    for d in v["dips"]:
        s = pause_score(d)
        if voice:
            s += recited(v, 0, d["fade"]) - recited(v, d["back"], v["length"])
        if pace:
            s -= 1.5 * min(4.0, abs(gap(v, d)))
        scored.append((s, d))
    return sorted(scored, key=lambda x: -x[0])


def pieces(v, price=6.0):
    """Best alternation recitation, Wolof, recitation, Wolof… and its score."""
    in_arabic, in_wolof, before = (0.0, []), (-1e9, []), 0.0
    for d in v["dips"]:
        middle = (d["fade"] + d["back"]) / 2
        gain, before = recited(v, before, middle), middle
        in_arabic = (in_arabic[0] + gain, in_arabic[1])
        in_wolof = (in_wolof[0] - gain, in_wolof[1])
        s = pause_score(d)
        to_wolof = (in_arabic[0] + s, in_arabic[1] + [d])
        to_arabic = (in_wolof[0] + s - price, in_wolof[1] + [d])
        in_wolof = max(in_wolof, to_wolof, key=lambda x: x[0])
        in_arabic = max(in_arabic, to_arabic, key=lambda x: x[0])
    return in_wolof[0] - recited(v, before, v["length"]), in_wolof[1]


def choose(v):
    ranked = ranking(v)
    v["best"] = ranked[0][1] if ranked else None
    v["margin"] = ranked[0][0] - ranked[1][0] if len(ranked) > 1 else 20.0
    v["turns"], v["gain"] = [], 0.0
    if v["best"] and v["opinion"]:
        total, v["turns"] = pieces(v)
        d = v["best"]
        middle = (d["fade"] + d["back"]) / 2
        v["gain"] = total - (pause_score(d) + recited(v, 0, middle)
                             - recited(v, middle, v["length"]))


def expect(everything):
    """Expected recitation length, learned from the other verses of the surah."""
    def case(v):
        trust = 1 / (1 + gap(v, v["best"]) ** 2) / (1 + 0.02 * v["expected"] ** 2)
        return v["units"], v["best"]["fade"], trust
    usable = [v for v in everything if v["best"]]
    common = fit_pace([case(v) for v in usable], PACE, 1.0)
    fresh = []
    for v in everything:
        others = [case(u) for u in usable if u["surah"] == v["surah"] and u is not v]
        pace = fit_pace(others, common, 2.0)
        fresh.append(sum(a * b for a, b in zip(pace, v["units"])))
    for v, value in zip(everything, fresh):
        v["expected"] = value


def trusted(v):
    return (v["best"] and v["margin"] > 2 and abs(gap(v, v["best"])) < 1.5
            and len(v["turns"]) < 2)


def examples(v):
    a, b = v["best"]["fade"] / HOP, v["best"]["back"] / HOP
    out = []
    for i, (row, share) in enumerate(zip(v["rows"], v["shares"])):
        at = i * STEP
        if share < VOICED:
            continue
        if 15 < at < a - 15:
            out.append((row, 1))
        elif b + 15 < at < len(v["rows"]) * STEP - 15:
            out.append((row, 0))
    return out


def accuracy(everything):
    good = total = 0
    for v in filter(trusted, everything):
        a, b = v["best"]["fade"], v["best"]["back"]
        for i, (o, share) in enumerate(zip(v["opinion"], v["shares"])):
            at = i * STEP * HOP
            if share >= VOICED and (0.3 < at < a - 0.3 or b + 0.3 < at < v["length"] - 0.3):
                total += 1
                good += (o > 0) == (at < a)
    return good / max(1, total)


def bit_lessons(v, margin):
    """The bits of sound of a trusted verse, away from its cut by this margin."""
    at = v["best"]
    return [(b["row"], int(b["end"] <= at["fade"] + 0.01)) for b in v["bits"]
            if b["voiced"] >= 0.15 and (b["end"] <= at["fade"] - margin + 0.01
                                        or b["start"] >= at["back"] + margin - 0.01)]


def opinion(weights, row):
    p = chance(weights, row)
    return max(-3.0, min(3.0, math.log((p + 1e-4) / (1 - p + 1e-4))))


def second_look(v, weights):
    """Chooses again between all the pauses, judging each bit of sound between two
    of them alone. The first look hears 0.6 s around: a short Wolof word stuck
    between the recitation and the real pause sounded like recitation to it."""
    for b in v["bits"]:
        b["opinion"] = opinion(weights, b["row"])
    worth = [b["opinion"] * min(1.5, b["voiced"]) if b["voiced"] >= 0.08 else 0.0
             for b in v["bits"]]
    sums = running(worth)
    scored = sorted(((2 * sums[i + 1] - sums[-1] + 0.15 * pause_score(d), i)
                     for i, d in enumerate(v["fine"])), reverse=True)
    if not scored:
        return
    i = scored[0][1]
    v["best"] = v["fine"][i]
    v["lead"] = scored[0][0] - scored[1][0] if len(scored) > 1 else 9.0
    v["last"] = next((b for b in v["bits"][i::-1] if b["voiced"] >= 0.08), v["bits"][i])
    v["next"] = next((b for b in v["bits"][i + 1:] if b["voiced"] >= 0.08), v["bits"][i + 1])
    v["close"] = [opinion(weights, v["last"]["tail"]), opinion(weights, v["next"]["head"])]


def verdict(v):
    """sure, listen, pieces or doubt, with the reason in French for the app file."""
    d = v["best"]
    if not d or d["length"] < 0.2 or d["depth"] < 10:
        return "doubt", "pas de pause nette"
    v["before"] = around(v, d["fade"] - 3, d["fade"] - 0.2)
    v["after"] = around(v, d["back"] + 0.2, d["back"] + 3)
    if len(v["turns"]) > 2 and v["gain"] > 12:
        if all(t["length"] >= 0.2 and t["depth"] >= 10 for t in v["turns"]):
            return "pieces", "plusieurs passages"
        return "doubt", "plusieurs passages, pauses peu nettes"
    if len(v["turns"]) > 1:
        return "doubt", "peut-être plusieurs passages"
    if v["before"] < 0.5 or v["after"] > -0.5:
        return "doubt", "la voix ne change pas nettement"
    # A short phrase between the recitation and the pause would be lost unnoticed.
    sharp = (around(v, d["fade"] - 1.2, d["fade"] - 0.1) >= 0.3
             and around(v, d["back"] + 0.1, d["back"] + 1.2) <= -0.3)
    by_voice = ranking(v, pace=False)[0][1] is d
    by_pace = ranking(v, voice=False)[0][1] is d
    if (sharp and by_voice and by_pace and v["margin"] >= SURE_MARGIN
            and abs(gap(v, d)) < 2.2):
        return "sure", ""
    if by_voice and v["margin"] >= 5 and abs(gap(v, d)) < 4:
        return "listen", "un indice ne concorde pas"
    return "doubt", "les indices ne concordent pas"


def voice_agrees(v):
    """Clue 3 alone, whatever the other pauses are worth."""
    d = v["best"]
    if not d or len(v["turns"]) > 1:
        return False
    at, purity = turning(v)
    before = min(v["last"]["opinion"], v["close"][0])
    after = max(v["next"]["opinion"], v["close"][1])
    if before < CERTAIN or after > -CERTAIN:
        return False
    return (purity >= PURE and d["fade"] - 0.45 <= at <= d["back"] + 0.45
            and around(v, d["fade"] - 1.2, d["fade"] - 0.1) >= 0.3
            and around(v, d["back"] + 0.1, d["back"] + 1.2) <= -0.3)


def segments(v):
    """Wolof passages in milliseconds."""
    end = int(v["length"] * 1000)
    if v["kind"] != "pieces":
        return [[max(0, round(v["best"]["cut"] * 1000)), end]]
    out = []
    for i, d in enumerate(v["turns"]):
        if i % 2 == 0:
            out.append([round(d["cut"] * 1000), end])
        else:  # the recitation starts again
            out[-1][1] = round(min(d["fade"] + 0.15, d["cut"]) * 1000)
    return out


# --- commands ---------------------------------------------------------------

def decide(surahs):
    texts = verses()
    jobs = [(s, a, t) for (s, a), t in texts.items() if s in surahs]
    paths = [AUDIO / f"{s:03d}" / f"{s:03d}-{a:03d}.mp3" for s, a, _ in jobs]
    absent = [p.name for p in paths if not p.exists()]
    if absent:
        raise SystemExit(f"no audio for {absent[:10]}, run couper.py fetch first")
    (WORK / "bandes").mkdir(parents=True, exist_ok=True)
    with ThreadPoolExecutor(10) as pool:
        list(pool.map(measure, paths))
    with ProcessPoolExecutor() as pool:
        everything = list(pool.map(prepare, jobs, chunksize=8))
        for v in everything:
            v["expected"] = sum(a * b for a, b in zip(PACE, v["units"]))
            v["turns"] = []
        for _ in range(3):
            for v in everything:
                choose(v)
            expect(everything)
        # A surah is always judged by a classifier that never heard it.
        order = sorted(surahs)
        random.Random(3).shuffle(order)
        fold = {s: i % FOLDS for i, s in enumerate(order)}
        for turn in range(3):
            lessons = []
            for k in range(FOLDS):
                rows = [r for v in everything if fold[v["surah"]] != k and trusted(v)
                        for r in examples(v)]
                random.Random(turn).shuffle(rows)
                lessons.append((rows[:7000], None, 120, 0.02))
            common = list(pool.map(learn, lessons))
            for v in everything:
                judge(v, common[fold[v["surah"]]])
                choose(v)
            expect(everything)
        print(f"voice told right on unseen surahs: {accuracy(everything):.1%}")
        # Then it gets used to each surah, never from the verse it judges.
        groups = [(s, k) for s in sorted(surahs) for k in range(3)]
        lessons = [([r for v in everything
                     if v["surah"] == s and v["ayah"] % 3 != k and trusted(v)
                     for r in examples(v)], common[fold[s]], 60, 0.03)
                   for s, k in groups]
        own = dict(zip(groups, pool.map(learn, lessons)))
    for v in everything:
        judge(v, own[v["surah"], v["ayah"] % 3])
    for _ in range(2):
        for v in everything:
            choose(v)
        expect(everything)
    print(f"voice told right on unseen verses: {accuracy(everything):.1%}")
    for v in everything:
        v["kind"], v["why"] = verdict(v)
    # Second look. First lessons keep away from the cuts, which may be off by a word.
    for margin in (1.2, 0.0):
        single = [v for v in everything if trusted(v)]
        with ProcessPoolExecutor() as pool:
            lessons = []
            for k in range(FOLDS):
                rows = [r for v in single if fold[v["surah"]] != k
                        for r in bit_lessons(v, margin)]
                random.Random(k).shuffle(rows)
                lessons.append((rows[:7000], None, 150, 0.02))
            common = list(pool.map(learn, lessons))
            lessons = [([r for v in single if v["surah"] == s and v["ayah"] % 3 != k
                         for r in bit_lessons(v, margin)], common[fold[s]], 60, 0.05)
                       for s, k in groups]
            own = dict(zip(groups, pool.map(learn, lessons)))
        for v in everything:
            if v["best"]:
                second_look(v, own[v["surah"], v["ayah"] % 3])
    state = json.loads(STATE.read_text()) if STATE.exists() else {}
    for v in everything:
        state[f"{v['surah']}:{v['ayah']}"] = {
            "kind": v["kind"], "why": v["why"], "bytes": v["bytes"],
            "duration": int(v["length"] * 1000),
            "margin": round(v["margin"], 1),
            "gap": round(gap(v, v["best"]), 1) if v["best"] else None,
            "segments": segments(v) if v["best"] else None,
            "turns": [round((d["fade"] + d["back"]) / 2, 2) for d in v["turns"]],
            "voice": voice_agrees(v),
            "sides": [round(v[k]["opinion"], 1) for k in ("last", "next")]
                     if v["best"] else None,
            "close": [round(o, 1) for o in v["close"]] if v["best"] else None,
            "lead": round(v["lead"], 1) if v["best"] else None,
        }
    STATE.write_text(json.dumps(state, indent=1), encoding="utf-8")
    for s in sorted(surahs):
        kinds = [v["kind"] for v in everything if v["surah"] == s]
        print(f"{s}: " + ", ".join(f"{kinds.count(k)} {k}" for k in
                                   ("sure", "listen", "pieces", "doubt") if k in kinds))


def words(piece):
    """What a piece of sound is, from its likeness with the verse. Under six
    letters the model misreads too much to prove anything."""
    # In a long surah, ten letters of Wolof look like some verse by chance.
    if piece["verse"] is not None and (piece["fits"] >= 0.8 and piece["letters"] >= 12
                                       or piece["fits"] >= 0.95 and piece["letters"] >= 9):
        return "other"
    clear = piece["like"] - piece["chance"] >= 0.25
    if piece["letters"] >= 6 and piece["like"] >= 0.75 and clear:
        return "recited"
    if piece["letters"] >= 6 and piece["like"] <= 0.55:
        return "wolof"
    return "?"


def words_agree(r, heard):
    """Clue 4: the whole verse is recited outside the passages, none of it inside.
    Returns "" or what is wrong, in French for the app file."""
    spans, after, reach, found, others = [], [], 0.0, 0, 0
    for piece in heard["pieces"]:
        middle = (piece["start"] + piece["end"]) * 500
        kind = words(piece)
        others += kind == "other"
        inside = [i for i, (a, b) in enumerate(r["segments"]) if a <= middle <= b]
        if inside:
            after.append(kind)
            continue
        likely = kind == "recited" or (kind == "?" and piece["like"] >= 0.5)
        done = reach >= 0.9
        if likely:
            reach = max(reach, piece["upto"])
            found += round(piece["letters"] * piece["like"])
        # which passage of Wolof this piece comes before
        turn = sum(b < middle for a, b in r["segments"])
        unlike = kind == "wolof" or (kind == "?" and piece["like"] <= 0.4)
        spans.append((turn, kind, piece["end"] - piece["start"], done and unlike))
    if others:
        return "le fichier contient un autre verset"
    if "recited" in after:
        return "récitation entendue après la coupe"
    if "wolof" not in after:
        return "wolof non reconnu après la coupe"
    for turn in {s[0] for s in spans}:
        last = [s for s in spans if s[0] == turn][-1]
        if last[3]:
            return "wolof possible avant la coupe"
    if any(kind == "wolof" and size >= 2.5 for _, kind, size, _ in spans):
        return MIDDLE
    if reach < 0.85 or found < 0.6 * heard["letters"]:
        return INCOMPLETE
    return ""


def mixed_voices(judge):
    """The second judge hears more than a second of Wolof before the cut, or of
    recitation after it. Shorter is often an Arabic formula said by the translator."""
    return max(judge.get("wolof_before", 0), judge.get("recited_after", 0)) > 1.0


def conclude():
    """sure: every clue agrees. likely: one clue is shy, but the second judge cuts
    at the very same place. borrowed: we rely on the second judge.
    listen: worth an ear. doubt: no cut."""
    state = json.loads(STATE.read_text())
    second = json.loads(ARBITRE.read_text()) if ARBITRE.exists() else {}
    counts = {}
    for path in sorted((WORK / "asr").glob("*.json")):
        surah = int(path.stem)
        for ayah, heard in json.loads(path.read_text(encoding="utf-8")).items():
            r = state.get(f"{surah}:{ayah}")
            if not r or not r["segments"]:
                continue
            wrong = words_agree(r, heard)
            judge = second.get(f"{surah}:{ayah}", {"cuts": [-9]})
            others = judge["cuts"]
            apart = max(abs(c - r["segments"][0][0] / 1000) for c in others)
            several = len(r["segments"]) > 1
            if heard["cuts"] != r["segments"]:
                raise SystemExit(f"{surah}:{ayah}: run reconnaitre.py again")
            mixed = mixed_voices(judge)
            if 0 < sum(end - start for start, end in r["segments"]) < SHORTEST:
                r["final"], r["why"] = "doubt", "pas de wolof dans le fichier"
            elif mixed:
                r["final"], r["why"] = "doubt", wrong or "récitation et wolof mélangés"
            elif r.get("between", 0) >= 0.25:
                r["final"], r["why"] = "listen", "un mot entre les deux coupes, à écouter"
            elif wrong == MIDDLE and apart <= SAME and not several or (
                    r.get("borrowed") and wrong in ("", MIDDLE)):
                # The model misreads some recitations (surahs 2 and 3) as Wolof.
                r["final"], r["why"] = "borrowed", "coupe du deuxième juge"
            elif r.get("borrowed"):
                r["final"], r["why"] = "doubt", wrong
            elif apart <= SAME and not several and (
                    wrong == INCOMPLETE or not wrong and not r["voice"]):
                r["final"], r["why"] = "likely", "confirmé par une seule mesure"
            elif wrong or any(start >= end for start, end in r["segments"]):
                r["final"], r["why"] = "doubt", wrong or "passages mal séparés"
            elif several:
                r["final"], r["why"] = "pieces", "plusieurs passages"
            elif r["voice"] and r["lead"] >= LEAD and apart <= 0.25:
                r["final"], r["why"] = "sure", ""
            elif r["voice"]:
                r["final"], r["why"] = "listen", "deux mesures ne donnent pas la même coupe"
            else:
                r["final"], r["why"] = "listen", "la voix ne change pas nettement"
            counts.setdefault(surah, []).append(r["final"])
    for key, r in state.items():
        if "final" not in r:
            r["final"], r["why"] = "doubt", r["why"] or "pas encore vérifié"
    STATE.write_text(json.dumps(state, indent=1), encoding="utf-8")
    for surah, kinds in counts.items():
        print(f"{surah}: " + ", ".join(f"{kinds.count(k)} {k}" for k in
                                       ("sure", "likely", "borrowed", "listen", "pieces",
                                        "doubt") if k in kinds))
    deliver(state)


def borrow():
    """Where our cut is not accepted and both networks of the second judge agree on
    another one, tries theirs. Often our cut fell before the last word, held long
    after a short dip. reconnaitre.py must then listen again, and conclude decide."""
    state, second, heard = json.loads(STATE.read_text()), json.loads(ARBITRE.read_text()), reference()
    taken = {}
    for key, r in state.items():
        judge = second.get(key, {"cuts": [0, 9]})
        first, other = judge["cuts"]
        several = len(r["segments"]) > 1  # often one passage, with long silences
        if (key in heard or r["final"] not in ("listen", "doubt", "pieces")
                or r.get("borrowed") or r["why"] == "le fichier contient un autre verset"
                or mixed_voices(judge)
                or abs(first - other) > SAME
                or not several and abs(first - r["segments"][0][0] / 1000) <= SAME):
            continue
        r["borrowed"] = r["segments"]  # what we had
        r["segments"] = [[round(500 * (first + other)), r["duration"]]]
        surah = key.split(":")[0]
        taken[surah] = taken.get(surah, 0) + 1
    STATE.write_text(json.dumps(state, indent=1), encoding="utf-8")
    print(f"{sum(taken.values())} cuts borrowed, now run: reconnaitre.py " + " ".join(taken))


def reference():
    return json.loads((HERE / "reference.json").read_text(encoding="utf-8"))["verses"]


def refusals():
    """Cuts that Saliou judged wrong: never deliver them again as they were."""
    return json.loads((HERE / "reference.json").read_text(encoding="utf-8")).get("refused", {})


def deliver(state):
    """Only what is sure, likely or was listened to gets a cut."""
    heard, refused, surahs = reference(), refusals(), {}
    for key, r in sorted(state.items(), key=lambda x: [int(n) for n in x[0].split(":")]):
        surah, ayah = key.split(":")
        entry = {"octets": r["bytes"], "wolof": None}
        if key in heard:
            entry["wolof"] = [[a, min(b, r["duration"])] for a, b in heard[key]]
            if r["final"] == "sure" and abs(heard[key][0][0] - r["segments"][0][0]) > 300:
                print(f"{key}: listened {heard[key][0][0]}, the method says "
                      f"{r['segments'][0][0]} and is sure: listen again")
        elif r["final"] in KEPT_KINDS and r["segments"] != refused.get(key, {}).get("cut"):
            entry["wolof"] = r["segments"]
        else:
            entry["raison"] = r["why"]
        last = 0
        for start, end in entry["wolof"] or []:
            if not last <= start < end <= r["duration"]:
                raise SystemExit(f"{key}: impossible passage {start}-{end}")
            last = end
        surahs.setdefault(surah, {"versets": {}})["versets"][ayah] = entry
    lines = json.dumps({"schema": 1, "recitateur": "imamsarr", "unite": "ms",
                        "sourates": surahs}, ensure_ascii=False, indent=1)
    OUTPUT.write_text(lines + "\n", encoding="utf-8")
    cut = sum(1 for s in surahs.values() for v in s["versets"].values() if v["wolof"])
    print(f"{OUTPUT.name}: {cut} verses cut of {len(state)}")


def check():
    state, right, unsure, wrong = json.loads(STATE.read_text()), [], [], []
    for key, expected in reference().items():
        r = state.get(key)
        if not r:
            continue
        off = (r["segments"][0][0] - expected[0][0]) / 1000 if r["segments"] else None
        close = off is not None and abs(off) <= 0.2
        (right if close else wrong if r.get("final", r["kind"]) == "sure" else unsure).append((key, off))
    print(f"same cut as the one listened to: {right}")
    print(f"different, but the method was not sure: {unsure}")
    print(f"different and the method was sure: {wrong}")
    delivered(state)


def delivered(state):
    """The file for the app: every verse there, right sizes, passages in order."""
    surahs = json.loads(OUTPUT.read_text(encoding="utf-8"))["sourates"]
    heard, refused, wrong, total = reference(), refusals(), [], 0
    for surah, ayah in verses():
        if str(surah) not in surahs:
            continue
        total += 1
        key, entry = f"{surah}:{ayah}", surahs[str(surah)]["versets"].get(str(ayah))
        path = AUDIO / f"{surah:03d}" / f"{surah:03d}-{ayah:03d}.mp3"
        if not entry or entry["octets"] != path.stat().st_size:
            wrong.append((key, "missing or other audio"))
        elif entry["wolof"] is None:
            if not entry.get("raison"):
                wrong.append((key, "no reason"))
        else:
            edges = [t for passage in entry["wolof"] for t in passage]
            if edges != sorted(set(edges)) or edges[0] < 0 or edges[-1] > state[key]["duration"]:
                wrong.append((key, "passages out of order"))
            if key not in heard and (state[key]["final"] not in KEPT_KINDS or state[key]["segments"]
                                     == refused.get(key, {}).get("cut")):
                wrong.append((key, "should have no cut"))
    print(f"{OUTPUT.name}: {total} verses of {len(surahs)} surahs, wrong: {wrong or 'none'}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawTextHelpFormatter)
    parser.add_argument("action", choices=["decide", "conclude", "borrow", "check"])
    parser.add_argument("surahs", nargs="*", type=int)
    options = parser.parse_args()
    if options.action == "decide":
        decide(set(options.surahs) or parser.error("which surahs?"))
    elif options.action == "conclude":
        conclude()
    elif options.action == "borrow":
        borrow()
    else:
        check()
