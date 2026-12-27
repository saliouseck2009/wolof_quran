#!/usr/bin/env python3
"""Prepares the audio of the reciters: one mp3 per verse, that the app can put
end to end with the Wolof of the imam. Needs Python 3 and ffmpeg.

  preparer.py voix basfar 1 36        fichiers/basfar/001/001-001.mp3 …
  preparer.py wolof 1 36              fichiers/wolof-imamsarr/001/001-001.mp3 …
  preparer.py coller basfar 1 36      fichiers/basfar+wolof/… as the app will do it

Without a surah: all of them. `--versets 2:1 2:282` takes only these verses.
`--egaliser 0.5` also brings the verses of a surah closer to each other.

Every file has the same format, 44.1 kHz mono at a constant 64 kbit/s, where no
frame borrows bytes from another (no bit reservoir): two of them put end to end
are a right mp3. They carry no header at all: an « Info » frame gives the length
of its own file, and a player would believe it for the two together.
"""
import argparse
import math
import re
import statistics
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
CUTTING = HERE.parent / "decoupe-wolof"
sys.path.insert(0, str(CUTTING))
from couper import AUDIO, ONE_EAR, verses  # noqa: E402
from isoler import CUTS, graph  # noqa: E402

SOURCES, OUT = HERE / "sources", HERE / "fichiers"
WOLOF = "wolof-imamsarr"
FORMAT = ["-ac", "1", "-ar", "44100", "-c:a", "libmp3lame", "-b:a", "64k",
          "-reservoir", "0", "-write_xing", "0", "-id3v2_version", "0",
          "-map_metadata", "-1", "-f", "mp3"]
FRAME_SAMPLES, RATE = 1152, 44100
WORKERS = 4

LOUDNESS = -16.0  # LUFS, close to what the Wolof already has
PEAK = 0.89  # -1 dB
REST = 0.45  # seconds between the recitation and what follows
QUIET = "-50dB"

# The basmala opens the surahs, but the first (it is its verse 1) and the ninth.
BASMALA = (1, 1)
WITHOUT_BASMALA = (1, 9)


def ffmpeg(*args):
    done = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-y", *args],
                          capture_output=True, text=True)
    if done.returncode:
        raise SystemExit(f"ffmpeg failed: {done.stderr[-500:]}")
    return done.stderr


def loudness(source, filters):
    """(LUFS, seconds) of a sound once filtered. LUFS is None when too short."""
    said = ffmpeg("-i", str(source), "-filter_complex",
                  f"{filters};[o]ebur128[m]", "-map", "[m]", "-f", "null", "-")
    level = float(re.findall(r"I:\s+(-?[\d.]+|-inf) LUFS", said)[-1])
    h, m, s = re.findall(r"time=(\d+):(\d+):([\d.]+)", said)[-1]
    return (level if level > -60 else None), int(h) * 3600 + int(m) * 60 + float(s)


def recitation(_):
    """The silences around the verse go, a same rest follows it."""
    trim = f"silenceremove=start_periods=1:start_silence={{}}:start_threshold={QUIET}"
    return (f"[0:a]pan=mono|c0=0.5*c0+0.5*c1,aresample={RATE},{trim.format(0.05)},"
            f"areverse,{trim.format(0.15)},afade=t=in:d=0.02,areverse,"
            f"apad=pad_dur={REST - 0.15}[o]")


def voice_source(reciter, surah, ayah):
    return SOURCES / reciter / f"{surah:03d}{ayah:03d}.mp3"


def wolof_source(_, surah, ayah):
    path = AUDIO / f"{surah:03d}" / f"{surah:03d}-{ayah:03d}.mp3"
    if path.stat().st_size != CUTS[str(surah)]["versets"][str(ayah)]["octets"]:
        raise SystemExit(f"{path.name}: the audio is no longer the one that was measured")
    return path


def gains(measures, even):
    """What each verse needs, in dB. The whole surah is brought to LOUDNESS; `even`
    is the share of the difference with its surah that a verse loses."""
    known = [(level, length) for level, length in measures.values() if level]
    total = sum(length for _, length in known)
    # The mean power: what a loudness meter gives for the surah in one piece.
    power = sum(10 ** (level / 10) * length for level, length in known) / total
    surah = 10 * math.log10(power)
    out = {}
    for ayah, (level, _) in measures.items():
        apart = max(-8.0, min(8.0, surah - (level or surah)))
        out[ayah] = LOUDNESS - surah + even * apart
    return out


def prepare(name, surah, ayahs, source_of, filters_of, even, folder):
    """Writes the verses of one surah, and returns what was measured."""
    target = OUT / folder / f"{surah:03d}"
    target.mkdir(parents=True, exist_ok=True)
    jobs = {a: (source_of(name, surah, a), filters_of((surah, a))) for a in ayahs}
    if name != WOLOF and surah not in WITHOUT_BASMALA and 1 in ayahs:
        jobs[0] = (source_of(name, *BASMALA), filters_of(BASMALA))
    with ThreadPoolExecutor(WORKERS) as pool:
        measures = dict(zip(jobs, pool.map(lambda job: loudness(*job), jobs.values())))
        gain = gains(measures, even)

        def write(ayah):
            source, filters = jobs[ayah]
            path = target / f"{surah:03d}-{ayah:03d}.mp3"
            ffmpeg("-i", str(source), "-filter_complex",
                   f"{filters};[o]volume={gain[ayah]:.2f}dB,"
                   f"alimiter=limit={PEAK}:level=disabled:attack=2:release=50[g]",
                   "-map", "[g]", *FORMAT, str(path))
            check(path)

        list(pool.map(write, jobs))
    levels = [level for level, _ in measures.values() if level]
    print(f"{folder} {surah}: {len(jobs)} files, "
          f"{sum(length for _, length in measures.values()):.0f} s, "
          f"was {statistics.median(levels):.1f} LUFS "
          f"({min(levels):.1f} to {max(levels):.1f})", flush=True)


def frames(data):
    """Sizes of the frames of a file made here. Raises on anything else."""
    sizes, at = [], 0
    while at < len(data):
        head = data[at:at + 4]
        # MPEG 1 layer III, 64 kbit/s, 44.1 kHz, mono
        if len(head) < 4 or head[0] != 0xFF or head[1] & 0xFE != 0xFA or \
                head[2] & 0xFC != 0x50 or head[3] >> 6 != 3:
            raise ValueError(f"not a frame of the right format at byte {at}")
        side = at + (4 if head[1] & 1 else 6)
        if data[side] << 1 | data[side + 1] >> 7:
            raise ValueError(f"the frame at byte {at} borrows from another")
        size = 144 * 64000 // RATE + (head[2] >> 1 & 1)
        if data[side + 17:side + 21] in (b"Xing", b"Info"):
            raise ValueError("an info frame")
        sizes.append(size)
        at += size
    if at != len(data):
        raise ValueError("the last frame is cut")
    return sizes


def check(path):
    try:
        return len(frames(path.read_bytes())) * FRAME_SAMPLES / RATE
    except ValueError as error:
        raise SystemExit(f"{path}: {error}")


def join(voice, surah, ayahs):
    """What the app does: the bytes of the recitation, then those of the Wolof."""
    target = OUT / f"{voice}+wolof" / f"{surah:03d}"
    target.mkdir(parents=True, exist_ok=True)
    for path in sorted((OUT / voice / f"{surah:03d}").glob("*.mp3")):
        ayah = int(path.stem[4:])
        if ayah and ayah not in ayahs:
            continue
        wolof = OUT / WOLOF / f"{surah:03d}" / path.name
        data = path.read_bytes() + (wolof.read_bytes() if ayah else b"")
        (target / path.name).write_bytes(data)
        check(target / path.name)
    print(f"{voice}+wolof {surah}: joined", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("what", choices=["voix", "wolof", "coller"])
    parser.add_argument("rest", nargs="*")
    parser.add_argument("--versets", nargs="+", default=[])
    parser.add_argument("--egaliser", type=float, default=0.0)
    parser.add_argument("--dossier", help="another folder name, to compare settings")
    args = parser.parse_args()
    rest = list(args.rest)
    voice = WOLOF if args.what == "wolof" else rest.pop(0)

    wanted = {}
    for surah, ayah in verses():
        wanted.setdefault(surah, []).append(ayah)
    if args.versets:
        chosen = {}
        for ref in args.versets:
            surah, ayah = map(int, ref.split(":"))
            chosen.setdefault(surah, []).append(ayah)
        wanted = chosen
    elif rest:
        wanted = {int(s): wanted[int(s)] for s in rest}

    for surah, ayahs in wanted.items():
        if args.what == "voix":
            prepare(voice, surah, ayahs, voice_source, recitation, args.egaliser,
                    args.dossier or voice)
        elif args.what == "wolof":
            prepare(WOLOF, surah, ayahs, wolof_source,
                    lambda key: graph(CUTS[str(key[0])]["versets"][str(key[1])]["wolof"]),
                    args.egaliser, WOLOF)
        else:
            join(args.dossier or voice, surah, ayahs)


if __name__ == "__main__":
    main()
