#!/usr/bin/env python3
"""Write the cuts for the app: assets/audio/wolof_cuts_imamsarr.json.

Run it again after any change of debuts-wolof.json. Needs only Python 3 and the
files of audio/, which are only read.

For each surah, one list per verse, in order, all in milliseconds:
    [duration of the whole file, start]                      to the end of the file
    [duration of the whole file, start, end, start, end, start]  several passages
The duration tells the app whether the file on the phone is the one that was cut.
"""
import hashlib
import json
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

from recopier import HERE, SR, parse, source

OUT = HERE.parents[2] / "assets/audio/wolof_cuts_imamsarr.json"

def verse(job):
    surah, number, passages = job
    frames = parse(source(surah, number).read_bytes())[0]
    duration = len(frames) * frames[0].n * 1000 // SR[frames[0].ver][frames[0].sri]
    return [duration, *[t for p in passages for t in p][:-1]]

def main():
    data = json.load(open(HERE / "debuts-wolof.json"))["sourates"]
    jobs = [(int(s), int(v), data[s]["versets"][v]["wolof"]) for s in sorted(data, key=int) for v in sorted(data[s]["versets"], key=int)]
    with ProcessPoolExecutor(4) as pool: rows = list(pool.map(verse, jobs, chunksize=50))
    surahs = {}
    for (surah, number, _), row in zip(jobs, rows):
        verses = surahs.setdefault(str(surah), [])
        assert number == len(verses) + 1, (surah, number)
        verses.append(row)
    text = json.dumps(surahs, separators=(",", ":"))
    version = hashlib.sha256(text.encode()).hexdigest()[:8]
    OUT.parent.mkdir(exist_ok=True)
    OUT.write_text(json.dumps({"schema": 1, "version": version, "surahs": surahs}, separators=(",", ":")) + "\n")
    print(len(rows), "verses,", sum(len(r) > 2 for r in rows), "in several passages, version", version, "-", OUT.stat().st_size // 1024, "KB")

if __name__ == "__main__":
    main()
