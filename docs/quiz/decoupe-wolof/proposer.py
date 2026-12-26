#!/usr/bin/env python3
"""Proposes cuts for the verses that voix.py left without one, for verifier.py.

Nothing here is delivered: Saliou listens to each of them. The first proposal is the
best guess, the others are what the other clues say. When recitation and Wolof
alternate, the verse is split at its pauses, following the second judge's opinion.
Run voix.py conclude first.

  modeles/venv/bin/python proposer.py            writes work/propositions.json
  modeles/venv/bin/python proposer.py between    for the cuts borrowed from the second
      judge: seconds of doubtful speech between his cut and ours, into work/voix.json.
      voix.py conclude no longer delivers those, they must be listened to.
"""
import json
import sys
from concurrent.futures import ProcessPoolExecutor

from arbitre import (ENERGY, FOLDS, FRAME, HOME, OUT, SEEDS, WORKERS, Net, fold, load,
                     np, opinions, torch, valleys)
from voix import OUTPUT, STATE

SWITCH = 8.0  # price of a change of voice; a clear second of voice is worth 8
SAME = 150  # ms
ASR, PROPOSALS = STATE.parent / "asr", STATE.parent / "propositions.json"


def curve(key):
    """The second judge's opinion every 20 ms: above 0 is recitation."""
    torch.set_num_threads(1)
    groups = {p.parent.name: json.loads(p.read_text()) for p in HOME.glob("*/learned.json")}
    surah = int(key.split(":")[0])
    group = next((g for g, v in groups.items() if surah in v["surahs"]), "base")
    holds = [fold(key)] if key in groups[group]["verses"] else range(FOLDS)
    x, voice, f = load(key)
    out = []
    for seed in range(SEEDS):
        for hold in holds:
            net = Net()
            net.load_state_dict(torch.load(HOME / group / f"net-{hold}-{seed}.pt"))
            out.append(opinions(net.eval(), x))
    return np.mean(out, 0), voice, f[:, ENERGY]


def split(opinion, voice, energy):
    """Wolof passages in ms, when the voice may change at any pause."""
    worth = np.concatenate([[0], np.cumsum(np.clip(opinion, -4, 4) * voice)]) * FRAME
    pauses = valleys(energy)
    edges = [0] + [p["low"] for p in pauses] + [len(energy)]
    best, back = [worth[edges[1]], -1e9], []  # recitation first, then Wolof
    for i, p in enumerate(pauses):
        price = SWITCH - 0.12 * min(p["depth"], 25) - 0.6 * min(
            (p["back"] - p["fade"]) * FRAME, 1.0)
        bit = worth[edges[i + 2]] - worth[edges[i + 1]]
        stay, turn = (best[0], best[1]), (best[1] - price, best[0] - price)
        back.append([turn[0] > stay[0], turn[1] > stay[1]])
        best = [max(stay[0], turn[0]) + bit, max(stay[1], turn[1]) - bit]
    state, turns = int(best[1] > best[0]), []
    for i in range(len(pauses) - 1, -1, -1):
        if back[i][state]:
            turns.append((pauses[i], state))
            state = 1 - state
    out, end = [], round(len(energy) * FRAME * 1000)
    for p, wolof in reversed(turns):
        if wolof:
            out.append([start_of(p), end])
        else:
            out[-1][1] = round(min(p["fade"] * FRAME + 0.15, p["rise"] * FRAME - 0.08) * 1000)
    return out


def start_of(pause):
    return max(0, round((pause["rise"] * FRAME - 0.08) * 1000))


def worth_in_words(pieces, passages):
    """How well the recognised words fit: the verse outside the passages, not inside."""
    total = 0.0
    for piece in pieces:
        middle = (piece["start"] + piece["end"]) * 500
        gain = piece["letters"] * (piece["like"] - 0.65)
        total += -gain if any(a <= middle <= b for a, b in passages) else gain
    return total


def recited_between(pieces, passages):
    """Do the words confirm the verse goes on between two passages?"""
    for (_, end), (start, _) in zip(passages, passages[1:]):
        inside = [p for p in pieces if end <= (p["start"] + p["end"]) * 500 <= start]
        letters = sum(p["letters"] for p in inside)
        if letters < 4 or sum(p["letters"] * p["like"] for p in inside) < 0.75 * letters:
            return False
    return True


def propose(job):
    key, row, judge, pieces = job
    opinion, voice, energy = curve(key)
    end, passages = row["duration"], split(opinion, voice, energy)
    passages = [[a, min(b, end)] for a, b in passages if a < end]
    pauses = [start_of(p) for p in valleys(energy)]
    first, second = ([[round(c * 1000), end]] for c in judge["cuts"])
    ours = row.get("borrowed") or row["segments"]
    order = [first, second, ours, row["segments"]]
    # The words alone are often a pause too early: only a proposal, never the first,
    # unless they fall where our first method cuts and the second judge does not.
    words = max(([[round(p["start"] * 1000), end]] for p in pieces[1:]),
                key=lambda w: worth_in_words(pieces, w), default=None)
    if words and worth_in_words(pieces, words) > worth_in_words(pieces, first) + 1:
        near = min(pauses, key=lambda p: abs(p - words[0][0]), default=words[0][0])
        if abs(near - words[0][0]) <= 300:
            words = [[near, end]]
        if len(ours) == 1 and abs(words[0][0] - ours[0][0]) <= 400:
            order.insert(0, ours)
        else:
            order.append(words)
    if len(passages) > 1:
        order.insert(0 if recited_between(pieces, passages) else 1, passages)
    kept = []
    for p in order:
        if p and all(a < b for a, b in p) and not any(close(p, q) for q in kept):
            kept.append(p)
    return key, {"why": row["why"], "duration": end, "proposals": kept, "pauses": pauses,
                 "ends": [round(min(p["fade"] * FRAME + 0.15, p["rise"] * FRAME - 0.08) * 1000)
                          for p in valleys(energy)]}


def between(job):
    """Seconds of speech between the second judge's cut and ours, when it matters.
    Judge first: that speech is often the last Arabic word. Judge last: it is
    recitation if the judge is certain of it (3.2 or more on nearly every verse heard),
    and the start of the Wolof if it hesitates."""
    key, his, ours = job
    opinion, voice, energy = curve(key)
    a, b = (int(t / 1000 / FRAME) for t in sorted((his, ours)))
    seconds = float((energy > np.percentile(energy, 70) - 20)[a:b].sum() * FRAME)
    heard = voice[a:b]
    recited = float(opinion[a:b][heard].mean()) if heard.any() else 0.0
    # A first syllable of Wolof after a very short pause: 36 of 38 heard were ours.
    sooner = 0 < his - ours <= 600 and seconds >= 0.1 and recited <= 1.0
    if sooner or his > ours and recited >= 3.2:
        seconds = 0.0
    return key, round(seconds, 2), sooner


def fill_between():
    state = json.loads(STATE.read_text())
    jobs = [(k, r["segments"][0][0], r["borrowed"][0][0]) for k, r in state.items()
            if len(r.get("borrowed") or []) == 1
            and abs(r["segments"][0][0] - r["borrowed"][0][0]) > SAME]
    back = set()
    with ProcessPoolExecutor(WORKERS) as pool:
        for key, seconds, sooner in pool.map(between, jobs, chunksize=8):
            r = state[key]
            r["between"] = seconds
            if sooner:
                r["segments"] = [[r["borrowed"][0][0], r["duration"]]]
                back.add(key.split(":")[0])
    STATE.write_text(json.dumps(state, indent=1), encoding="utf-8")
    print(f"{len(jobs)} borrowed cuts moved, "
          f"{sum(r.get('between', 0) >= 0.25 for r in state.values())} are doubtful; cuts taken "
          "back to ours, now run: reconnaitre.py " + " ".join(sorted(back, key=int)))


def close(one, other):
    return len(one) == len(other) and all(
        abs(a - c) <= SAME and abs(b - d) <= SAME for (a, b), (c, d) in zip(one, other))


def main():
    state, second = json.loads(STATE.read_text()), json.loads(OUT.read_text())
    surahs = json.loads(OUTPUT.read_text(encoding="utf-8"))["sourates"]
    left = [f"{s}:{a}" for s, x in surahs.items() for a, v in x["versets"].items()
            if not v["wolof"]]
    heard = {s: json.loads((ASR / f"{int(s):03d}.json").read_text(encoding="utf-8"))
             for s in {k.split(":")[0] for k in left}}
    jobs = [(k, state[k], second[k], heard[k.split(":")[0]][k.split(":")[1]]["pieces"])
            for k in left]
    with ProcessPoolExecutor(WORKERS) as pool:
        found = dict(pool.map(propose, jobs, chunksize=8))
    PROPOSALS.write_text(json.dumps(found, indent=0), encoding="utf-8")
    several = [k for k, v in found.items() if len(v["proposals"][0]) > 1]
    print(f"{len(found)} verses, {len(several)} with several passages, "
          f"{sum(len(v['proposals']) > 1 for v in found.values())} with other proposals")


if __name__ == "__main__":
    fill_between() if sys.argv[1:] == ["between"] else main()
