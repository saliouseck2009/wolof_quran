#!/usr/bin/env python3
"""Writes the Wolof alone, from the cuts of debuts-wolof.json: one mp3 per verse
and one per surah. The files of audio/ are only read. Needs Python 3 and ffmpeg.

  python3 isoler.py 1 98 …   writes extraits/wolof-seul/001/001-001.mp3 …
                             and extraits/wolof-seul/sourate-001.mp3
  python3 isoler.py          the 114 surahs
"""
import json
import os
import subprocess
import sys
import time
from concurrent.futures import ThreadPoolExecutor

from couper import AUDIO, HERE, ONE_EAR

OUT = HERE / "extraits" / "wolof-seul"
CUTS = json.loads((HERE / "debuts-wolof.json").read_text(encoding="utf-8"))["sourates"]
SOUND = ["-ac", "1", "-ar", "44100", "-c:a", "libmp3lame", "-b:a", "64k"]
WORKERS = 4
REST = 0.25  # seconds of silence after each passage


def tags(title, track):
    return ["-map_metadata", "-1", "-metadata", f"title={title}", "-metadata", f"track={track}",
            "-metadata", "artist=Imam Assane Sarr",
            "-metadata", "album=Traduction du Coran en wolof"]


def graph(passages):
    """Cuts each passage to the sample, softens its edges, trims the silence at its end."""
    parts = [f"[0:a]{ONE_EAR},aresample=44100,atrim={a / 1000}:{b / 1000},"
             "asetpts=PTS-STARTPTS,afade=t=in:d=0.01,areverse,"
             "silenceremove=start_periods=1:start_silence=0.2:start_threshold=-50dB,"
             f"afade=t=in:d=0.03,areverse,apad=pad_dur={REST}[p{i}]"
             for i, (a, b) in enumerate(passages)]
    names = "".join(f"[p{i}]" for i in range(len(passages)))
    return ";".join(parts) + f";{names}concat=n={len(passages)}:v=0:a=1[o]"


def verse(surah, ayah):
    name = f"{surah:03d}/{surah:03d}-{ayah:03d}.mp3"
    source, target = AUDIO / name, OUT / name
    cut = CUTS[str(surah)]["versets"][str(ayah)]
    if source.stat().st_size != cut["octets"]:
        raise SystemExit(f"{name}: the audio is no longer the one that was measured")
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(source),
                    "-filter_complex", graph(cut["wolof"]), "-map", "[o]",
                    *tags(f"Sourate {surah}, verset {ayah}", ayah), *SOUND, str(target)], check=True)
    return target


def whole(surah, files):
    """Puts the verses end to end without compressing them again."""
    names = OUT / f"{surah:03d}.txt"
    names.write_text("".join(f"file '{os.path.relpath(f, OUT)}'\n" for f in files))
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "concat", "-i", str(names),
                    "-c", "copy", "-bsf:a", "setts=ts=N*DURATION",  # an even clock
                    *tags(f"Sourate {surah}", surah),
                    str(OUT / f"sourate-{surah:03d}.mp3")], check=True)
    names.unlink()


def main():
    begin, count = time.time(), 0
    surahs = [int(s) for s in sys.argv[1:]] or [int(s) for s in CUTS]
    with ThreadPoolExecutor(WORKERS) as pool:
        for surah in surahs:
            (OUT / f"{surah:03d}").mkdir(parents=True, exist_ok=True)
            ayahs = sorted(int(a) for a in CUTS[str(surah)]["versets"])
            whole(surah, list(pool.map(verse, [surah] * len(ayahs), ayahs)))
            count += len(ayahs)
    print(f"{len(surahs)} surahs, {count} verses, {time.time() - begin:.0f} s")


if __name__ == "__main__":
    main()
