#!/usr/bin/env python3
"""Transcribes every piece of sound between two pauses, and says how much it
looks like the verse. A second opinion that owes nothing to voix.py's classifier.

Run voix.py decide first. Needs the model in modeles/whisper-quran and the libraries in modeles/venv:

  modeles/venv/bin/python reconnaitre.py 50 51 …   writes work/asr/<surah>.json
  modeles/venv/bin/python reconnaitre.py files 17   which verse each file holds

The model knows the Quran by heart. On Wolof it writes Arabic-looking words, so
only the likeness with the verse counts. It also stops writing once the verse is
complete: it can miss a second of Wolof at the end of a piece.
"""
import json
import random
import re
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

import numpy as np
import torch
from transformers import (WhisperFeatureExtractor,
                          WhisperForConditionalGeneration, WhisperTokenizer)

from couper import AUDIO, HERE, ONE_EAR, WORK, verses
from voix import STATE, dips

MODEL = HERE / "modeles" / "whisper-quran"
RATE = 16000
SHORTEST, LONGEST = 0.8, 14.0  # seconds
BATCH = 32  # run one copy at a time: two of them fill the memory and crawl
LETTERS = re.compile("[^\u0621-\u064a]")


def bare(text):
    """Letters only, with the spellings that differ between editions merged."""
    text = text.replace("\u0670", "ا").replace("ٱ", "ا")
    text = re.sub("[أإآ]", "ا", text)
    for a, b in (("ى", "ي"), ("ة", "ه"), ("ؤ", "و"), ("ئ", "ي")):
        text = text.replace(a, b)
    return LETTERS.sub("", text).replace("ا", "").replace("ء", "")


def inside(piece, whole):
    """Where the piece fits best in the whole: (share of its letters found, end)."""
    if not piece or not whole:
        return 0.0, 0
    row = np.zeros(len(whole) + 1, dtype=np.int32)
    target = np.array([ord(c) for c in whole])
    steps = np.arange(len(whole) + 1)
    for i, c in enumerate(piece, 1):
        new = np.empty_like(row)
        new[0] = i
        new[1:] = np.minimum(row[1:] + 1, row[:-1] + (target != ord(c)))
        row = np.minimum.accumulate(new - steps) + steps  # letters skipped
    end = int(row.argmin())
    return max(0.0, 1 - row[end] / len(piece)), end


def pieces(curve, length, cuts):
    """Cuts at clear pauses, at any dip when a piece is too long, and always at
    the instants that voix.py proposes, so that both sides get judged."""
    found = dips(curve)
    marks = [(d["fade"] + d["back"]) / 2 for d in found
             if d["length"] >= 0.2 and d["depth"] >= 10]
    marks = [m for m in marks if all(abs(m - c) > 0.5 for c in cuts)]
    edges = [0.0] + sorted(marks + cuts) + [length]
    out = []
    for a, b in zip(edges, edges[1:]):
        inner = [(d["fade"] + d["back"]) / 2 for d in found
                 if a + 1 < (d["fade"] + d["back"]) / 2 < b - 1]
        while b - a > LONGEST:
            near = [t for t in inner if a + 1 < t <= a + LONGEST]
            stop = near[-1] if near else a + LONGEST
            out.append([a, stop])
            a = stop
        out.append([a, b])
    merged = []
    for a, b in out:
        if merged and a not in cuts and (
                b - a < SHORTEST or merged[-1][1] - merged[-1][0] < SHORTEST):
            merged[-1][1] = b
        else:
            merged.append([a, b])
    return merged


class Listener:
    def __init__(self):
        self.device = "mps" if torch.backends.mps.is_available() else "cpu"
        self.features = WhisperFeatureExtractor(feature_size=80)
        self.words = WhisperTokenizer.from_pretrained(MODEL)
        self.model = WhisperForConditionalGeneration.from_pretrained(
            MODEL, dtype=torch.float32).to(self.device).eval()
        self.start = self.words.convert_tokens_to_ids(
            ["<|startoftranscript|>", "<|ar|>", "<|transcribe|>", "<|notimestamps|>"])
        self.stop = self.words.convert_tokens_to_ids("<|endoftext|>")

    @torch.no_grad()
    def batch(self, clips, longest=110):
        """Greedy decoding, written here: the model ships no generation settings."""
        sound = self.features(clips, sampling_rate=RATE, return_tensors="pt")
        heard = self.model.model.encoder(sound.input_features.to(self.device))
        said = torch.tensor([self.start] * len(clips), device=self.device)
        last, memory = said, None
        done = torch.zeros(len(clips), dtype=torch.bool, device=self.device)
        # A looping answer never ends by itself: no one says 11 tokens a second.
        longest = min(longest, 14 + int(11 * max(len(c) for c in clips) / RATE))
        for turn in range(longest):
            out = self.model(encoder_outputs=(heard.last_hidden_state,),
                             decoder_input_ids=last, past_key_values=memory,
                             use_cache=True)
            memory = out.past_key_values
            token = out.logits[:, -1].argmax(-1).masked_fill(done, self.stop)
            said = torch.cat([said, token[:, None]], 1)
            done |= token == self.stop
            last = token[:, None]
            if turn % 8 == 7 and bool(done.all()):
                break
        texts = []
        for row in said[:, len(self.start):].tolist():
            row = row[:row.index(self.stop)] if self.stop in row else row
            texts.append(self.words.decode(row).strip())
        return texts


def sound(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", str(path), "-af", ONE_EAR,
                          "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True)
    return np.frombuffer(raw.stdout, dtype=np.float32)


def main(surahs):
    texts, state = verses(), json.loads(STATE.read_text())
    listener = Listener()
    (WORK / "asr").mkdir(exist_ok=True)
    everything = [bare(t) for t in texts.values() if len(bare(t)) > 20]
    for surah in surahs:
        begin = time.time()
        keys = [a for s, a in texts if s == surah]
        target, known = WORK / "asr" / f"{surah:03d}.json", {}
        if target.exists():
            known = json.loads(target.read_text(encoding="utf-8"))
        # Only the verses whose cut is new or has moved.
        whole_surah = keys
        keys = [a for a in keys if known.get(str(a), {}).get("cuts", 0)
                != state[f"{surah}:{a}"]["segments"]]
        if not keys:
            print(f"{surah}: already done", flush=True)
            continue
        paths = [AUDIO / f"{surah:03d}" / f"{surah:03d}-{a:03d}.mp3" for a in keys]
        with ThreadPoolExecutor(6) as pool:
            sounds = list(pool.map(sound, paths))
        jobs = []
        for ayah, path, wave in zip(keys, paths, sounds):
            curves = json.loads((WORK / "bandes" / f"{path.stem}.json").read_text())
            length, cuts = len(wave) / RATE, set()
            for start, end in state[f"{surah}:{ayah}"]["segments"] or []:
                cuts |= {start / 1000, end / 1000}
            cuts = sorted(c for c in cuts if 0.3 < c < length - 0.3)
            for a, b in pieces(curves["curves"][0], length, cuts):
                jobs.append((ayah, a, b, wave[int(a * RATE):int(b * RATE)]))
        order = sorted(range(len(jobs)), key=lambda i: len(jobs[i][3]))
        said = {}
        for k in range(0, len(order), BATCH):
            group = order[k:k + BATCH]
            said.update(zip(group, listener.batch([jobs[i][3] for i in group])))
            if listener.device == "mps":
                torch.mps.empty_cache()
        out = {a: {"cuts": state[f"{surah}:{a}"]["segments"],
                   "letters": len(bare(texts[surah, a])), "pieces": []} for a in keys}
        # The whole surah in a row, to see which verse a piece really comes from.
        rows = [bare(texts[surah, a]) for a in whole_surah]
        ends = np.cumsum([len(r) for r in rows])
        together = "".join(rows)
        for i, (ayah, a, b, _) in enumerate(jobs):
            piece, whole = bare(said[i]), bare(texts[surah, ayah])
            like, end = inside(piece, whole)
            # The same piece against other verses, cut to the same length: what
            # chance alone gives.
            draw = random.Random(f"{surah}:{ayah}:{i}")
            best, place = inside(piece, together)
            other = whole_surah[int(np.searchsorted(ends, place))]
            others = [inside(piece, "".join(draw.sample(everything, 4))[:len(whole)])[0]
                      for _ in range(12)]
            out[ayah]["pieces"].append({"start": round(a, 2), "end": round(b, 2),
                              "text": said[i], "letters": len(piece),
                              "like": round(like, 2),
                              "chance": round(float(np.mean(others)), 2),
                              "upto": round(end / max(1, len(whole)), 2),
                              # another verse only when it fits clearly better
                              "verse": other if best > like + 0.2 else None,
                              "fits": round(best, 2)})
        merged = {str(a): out.get(a) or known[str(a)] for a in whole_surah}
        target.write_text(
            json.dumps(merged, ensure_ascii=False, indent=1), encoding="utf-8")
        print(f"{surah}: {len(jobs)} pieces, {time.time() - begin:.0f} s", flush=True)


def files(surahs):
    """Does each file hold its own verse? Listens to its first 14 seconds."""
    texts, listener = verses(), Listener()
    for surah in surahs:
        keys = [a for s, a in texts if s == surah]
        paths = [AUDIO / f"{surah:03d}" / f"{surah:03d}-{a:03d}.mp3" for a in keys]
        with ThreadPoolExecutor(4) as pool:
            sounds = [w[:14 * RATE] for w in pool.map(sound, paths)]
        order, said = sorted(range(len(keys)), key=lambda i: len(sounds[i])), {}
        for k in range(0, len(order), BATCH):
            group = order[k:k + BATCH]
            said.update(zip(group, listener.batch([sounds[i] for i in group])))
            if listener.device == "mps":
                torch.mps.empty_cache()
        wrong = []
        for i, ayah in enumerate(keys):
            piece = bare(said[i])[:50]
            fits = {a: inside(piece, bare(texts[surah, a]))[0]
                    for a in keys if abs(a - ayah) <= 6}
            best = max(fits, key=fits.get)
            if fits[best] >= 0.55 and fits[best] > fits[ayah] + 0.2:
                wrong.append(f"{ayah} sounds like {best}")
        print(f"{surah}: {len(keys)} files, " + (", ".join(wrong) or "each its own verse"),
              flush=True)


if __name__ == "__main__":
    if sys.argv[1:2] == ["files"]:
        files([int(n) for n in sys.argv[2:]])
    else:
        main([int(n) for n in sys.argv[1:]] or sys.exit(__doc__))
