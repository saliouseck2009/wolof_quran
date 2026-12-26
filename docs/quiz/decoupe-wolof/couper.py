#!/usr/bin/env python3
"""Finds where the Wolof translation starts in the tafsir audio.

Each file holds one verse: the imam recites it in Arabic, then translates it
into Wolof. Needs only Python 3 and ffmpeg.

  couper.py fetch 114            download a surah once, into audio/114/
  couper.py analyse 1 114        pauses and first guess, into work/<surah>.json
  couper.py extract 1 [--verses 1-7]   Wolof only, a beep between the verses
  couper.py check                compare the guesses with reference.json
"""
import argparse
import json
import re
import shutil
import statistics
import subprocess
import urllib.request
import zipfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
AUDIO, WORK, LISTEN = HERE / "audio", HERE / "work", HERE / "extraits"
BASE = "https://github.com/saliouseck2009/algo-practice/raw/refs/heads/main/imamsarr"
NAME = re.compile(r"^(\d{3})-(\d{3})\.mp3$")

NOISE_DB = -35  # quieter than this is a pause
MIN_PAUSE = 0.25  # seconds
KEPT = 0.10  # seconds of the pause kept before the Wolof


# Surah 2 has two microphones out of step: mixing them weakens the voice.
ONE_EAR = "pan=mono|c0=c0"


def run(*args):
    done = subprocess.run(args, capture_output=True, text=True)
    if done.returncode:
        raise SystemExit(f"{args[0]} failed: {done.stderr[-400:]}")
    return done


def verses():
    """{(surah, ayah): Arabic text}"""
    rows = (HERE / "versets.tsv").read_text(encoding="utf-8").splitlines()
    return {
        (int(s), int(a)): text for s, a, text in (row.split("\t") for row in rows)
    }


def letters(text):
    return len(re.sub("[^\u0621-\u064a]", "", text))


def fetch(surah, base):
    target = AUDIO / f"{surah:03d}"
    if target.exists():
        print(f"{surah}: already there")
        return
    AUDIO.mkdir(exist_ok=True)
    archive = AUDIO / f"{surah:03d}.zip.part"
    with urllib.request.urlopen(f"{base}/{surah:03d}.zip", timeout=60) as source:
        with archive.open("wb") as sink:
            shutil.copyfileobj(source, sink)
    partial = AUDIO / f"{surah:03d}.part"
    partial.mkdir(exist_ok=True)
    with zipfile.ZipFile(archive) as content:
        for entry in content.infolist():
            name = Path(entry.filename).name
            if NAME.match(name) and "__MACOSX" not in entry.filename:
                (partial / name).write_bytes(content.read(entry))
    partial.rename(target)
    archive.unlink()
    print(f"{surah}: {len(list(target.glob('*.mp3')))} files")


def pauses_of(path):
    """(duration, [[start, end], …]) in seconds."""
    probe = run("ffprobe", "-v", "error", "-show_entries", "format=duration",
                "-of", "csv=p=0", str(path))
    log = run("ffmpeg", "-hide_banner", "-nostats", "-i", str(path), "-af",
              f"silencedetect=noise={NOISE_DB}dB:d={MIN_PAUSE}", "-f", "null", "-")
    duration = float(probe.stdout)
    starts = [float(x) for x in re.findall(r"silence_start: (-?[\d.]+)", log.stderr)]
    ends = [float(x) for x in re.findall(r"silence_end: ([\d.]+)", log.stderr)]
    ends += [duration] * (len(starts) - len(ends))
    return duration, [[round(max(s, 0), 2), round(e, 2)] for s, e in zip(starts, ends)]


def analyse(surah, texts):
    files = sorted((AUDIO / f"{surah:03d}").glob("*.mp3"))
    if not files:
        raise SystemExit(f"{surah}: no audio, run fetch first")
    with ThreadPoolExecutor(6) as pool:
        measured = list(pool.map(pauses_of, files))
    rows = {}
    for path, (duration, pauses) in zip(files, measured):
        ayah = int(NAME.match(path.name)[2])
        if ayah == 0:
            continue  # the opening of the surah, not a verse
        inner = [p for p in pauses if p[0] > 0.05 and p[1] < duration - 0.05]
        voice = pauses[0][1] if pauses and pauses[0][0] <= 0.05 else 0.0
        rows[ayah] = {
            "bytes": path.stat().st_size,
            "duration": round(duration, 2),
            "voice_from": voice,
            "pauses": inner,
            "letters": letters(texts.get((surah, ayah), "")),
            "guess": round(inner[0][1] - KEPT, 2) if inner else None,
        }
    paces = [
        (r["pauses"][0][0] - r["voice_from"]) / r["letters"]
        for r in rows.values() if r["pauses"] and r["letters"]
    ]
    pace = statistics.median(paces) if paces else None
    for r in rows.values():
        doubt = []
        if not r["letters"]:
            doubt.append("no such verse in the Quran text")
        if not r["pauses"]:
            doubt.append("no pause")
        elif pace and r["letters"]:
            ratio = (r["pauses"][0][0] - r["voice_from"]) / (r["letters"] * pace)
            if not 0.6 <= ratio <= 1.7:
                doubt.append(f"recitation {ratio:.1f} times the usual pace")
        r["doubt"] = doubt
    missing = [a for (s, a) in texts if s == surah and a not in rows]
    WORK.mkdir(exist_ok=True)
    (WORK / f"{surah:03d}.json").write_text(
        json.dumps({"surah": surah, "missing": missing, "verses": rows}, indent=1),
        encoding="utf-8")
    doubtful = [a for a, r in rows.items() if r["doubt"]]
    print(f"{surah}: {len(rows)} verses, missing {missing}, in doubt {doubtful}")


def load(surah):
    path = WORK / f"{surah:03d}.json"
    if not path.exists():
        raise SystemExit(f"{surah}: run analyse first")
    return json.loads(path.read_text(encoding="utf-8"))["verses"]


def extract(surah, wanted):
    rows = load(surah)
    first, last = (int(x) for x in (wanted or "1-999").split("-"))
    kept = [(int(a), r) for a, r in rows.items()
            if first <= int(a) <= last and r["guess"] is not None][:20]
    if not kept:
        raise SystemExit("nothing to listen to")
    inputs, chains = [], []
    for i, (ayah, r) in enumerate(kept):
        inputs += ["-ss", str(r["guess"]), "-i",
                   str(AUDIO / f"{surah:03d}" / f"{surah:03d}-{ayah:03d}.mp3")]
        chains.append(f"[{i}:a]aresample=44100,aformat=channel_layouts=mono[v{i}];"
                      f"sine=frequency=880:duration=0.25:sample_rate=44100,"
                      f"volume=0.25,adelay=700,apad=pad_dur=0.6[b{i}]")
    joined = "".join(f"[v{i}][b{i}]" for i in range(len(kept)))
    graph = ";".join(chains) + f";{joined}concat=n={2 * len(kept)}:v=0:a=1[out]"
    LISTEN.mkdir(exist_ok=True)
    target = LISTEN / f"{surah:03d}-{kept[0][0]:03d}-{kept[-1][0]:03d}.mp3"
    run("ffmpeg", "-v", "error", "-y", *inputs, "-filter_complex", graph,
        "-map", "[out]", "-b:a", "96k", str(target))
    print(f"{target}  verses {[a for a, _ in kept]}")


def check():
    reference = json.loads((HERE / "reference.json").read_text(encoding="utf-8"))
    # voix.py's cuts when it has run, the longest pause otherwise.
    state = WORK / "voix.json"
    voice = json.loads(state.read_text(encoding="utf-8")) if state.exists() else {}
    wrong = total = unsure = 0
    for key, segments in reference["verses"].items():
        surah, ayah = key.split(":")
        if key in voice:
            if voice[key].get("final") not in ("sure", "likely", "borrowed"):
                unsure += 1
                continue
            guess = voice[key]["segments"][0][0] / 1000
        else:
            guess = load(int(surah)).get(ayah, {}).get("guess")
        total += 1
        if guess is None or abs(guess - segments[0][0] / 1000) > 0.2:
            wrong += 1
            print(f"{key}: guess {guess}, listened {segments[0][0] / 1000}")
    print(f"{total - wrong} of {total} verses agree with what was listened to")
    if unsure:
        print(f"{unsure} more were listened to, but the method alone does not cut them")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawTextHelpFormatter)
    parser.add_argument("action", choices=["fetch", "analyse", "extract", "check"])
    parser.add_argument("surahs", nargs="*", type=int)
    parser.add_argument("--verses", help="first-last, 20 verses at most")
    parser.add_argument("--base", default=BASE)
    options = parser.parse_args()
    if options.action == "check":
        check()
    else:
        known = verses() if options.action == "analyse" else None
        for number in options.surahs or parser.error("which surah?"):
            if options.action == "fetch":
                fetch(number, options.base)
            elif options.action == "analyse":
                analyse(number, known)
            else:
                extract(number, options.verses)
