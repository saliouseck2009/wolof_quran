#!/usr/bin/env python3
"""Prepares the audio of the reciters: one mp3 per verse, that the app can put
end to end with the Wolof of the imam. Needs Python 3 and ffmpeg.

  preparer.py voix basfar 1 36        fichiers/basfar/001/001-001.mp3 …
  preparer.py wolof 1 36              fichiers/wolof-imamsarr/001/001-001.mp3 …
  preparer.py coller basfar 1 36      fichiers/basfar+wolof/… as the app will do it

  preparer.py archives basfar 1 36    fichiers/archives/basfar/001.zip …
  preparer.py listes basfar 1 36      fichiers/listes/basfar/001.json …: size, CRC and
                                      length of each file, for a voice kept as one
                                      file per verse on another platform
  preparer.py catalogue               fichiers/archives/availability.json, from the
                                      archives made and voix.json: never by hand

Without a surah: all of them. `--versets 2:1 2:282` takes only these verses.
`--egaliser 0.5` also brings the verses of a surah closer to each other.

Every file has the same format, 44.1 kHz mono at a constant 64 kbit/s, where no
frame borrows bytes from another (no bit reservoir): two of them put end to end
are a right mp3. They carry no header at all: an « Info » frame gives the length
of its own file, and a player would believe it for the two together.
"""
import argparse
import json
import math
import re
import statistics
import subprocess
import sys
import zipfile
import zlib
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

HERE = Path(__file__).resolve().parent
CUTTING = HERE.parent / "decoupe-wolof"
sys.path.insert(0, str(CUTTING))
from couper import AUDIO, ONE_EAR, verses  # noqa: E402
from isoler import CUTS, graph  # noqa: E402

SOURCES, OUT = HERE / "sources", HERE / "fichiers"
ARCHIVES, LISTS = OUT / "archives", OUT / "listes"
RELEASES = "https://github.com/saliouseck2009/wolof_quran_content/releases/download"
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

# Seconds to take off the end of a source: a stray sound after the voice.
STRAY = {("basfar", 2, 115): 0.12}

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


def recitation(key, name=None):
    """The silences around the verse go, a same rest follows it."""
    stray = STRAY.get((name, *key))
    cut = f"areverse,atrim=start={stray},asetpts=PTS-STARTPTS,areverse," if stray else ""
    trim = f"silenceremove=start_periods=1:start_silence={{}}:start_threshold={QUIET}"
    return (f"[0:a]pan=mono|c0=0.5*c0+0.5*c1,aresample={RATE},{cut}{trim.format(0.05)},"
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


def complete(voice, surah, ayahs):
    """The folder of a surah and its files: every verse, and nothing else."""
    folder = OUT / voice / f"{surah:03d}"
    names = [f"{surah:03d}-{ayah:03d}.mp3" for ayah in ayahs]
    if voice != WOLOF and surah not in WITHOUT_BASMALA:
        names.insert(0, f"{surah:03d}-000.mp3")
    found = sorted(path.name for path in folder.glob("*.mp3"))
    if found != names:
        raise SystemExit(f"{folder}: {sorted(set(found) ^ set(names))[:5]} missing or unexpected")
    return folder, names


def listing(voice, surah, ayahs):
    """NNN.json: what the app checks before it keeps a file of a platform that is
    not ours. Made from the files that were listened to and checked."""
    folder, names = complete(voice, surah, ayahs)
    result = {}
    for name in names:
        data = (folder / name).read_bytes()
        result[str(int(name[4:7]))] = {"bytes": len(data), "crc": zlib.crc32(data),
                                       "ms": round(check(folder / name) * 1000)}
    target = LISTS / voice / f"{surah:03d}.json"
    target.parent.mkdir(parents=True, exist_ok=True)
    target.write_text(json.dumps({"verses": result}, separators=(",", ":")) + "\n",
                      encoding="utf-8")


def archive(voice, surah, ayahs):
    """NNN.zip. An mp3 does not get smaller."""
    folder, names = complete(voice, surah, ayahs)
    target = ARCHIVES / voice / f"{surah:03d}.zip"
    target.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(target, "w", zipfile.ZIP_STORED) as out:
        for name in names:
            check(folder / name)
            # Without the date, the same files always give the same archive.
            out.writestr(zipfile.ZipInfo(name, (2026, 1, 1, 0, 0, 0)),
                         (folder / name).read_bytes())


def catalogue(online):
    """The entries of the app for the archives made here, after those already
    online of other voices. `corrected` of voix.json holds the surahs whose
    archive was replaced, with their new version."""
    voices = json.loads((HERE / "voix.json").read_text(encoding="utf-8"))
    entries = []
    for name, voice in voices.items():
        made = {int(p.stem): p.stat().st_size for p in (ARCHIVES / name).glob("*.zip")}
        if not made:
            continue
        entry = {"id": name, "name": voice["name"], "arabicName": voice["arabicName"],
                 "content": voice["content"]}
        if voice["content"] == "arabic":
            entry["allowVideoExport"] = voice["allowVideoExport"]
        entry |= {"baseUrl": f"{RELEASES}/{voice['release']}",
                  "catalogVersion": voice["catalogVersion"],
                  "availableSurahs": sorted(made),
                  "surahs": {str(s): {"bytes": made[s],
                                      "version": voice["corrected"].get(str(s), 1)}
                             for s in sorted(made)}}
        entries.append(entry)
        print(f"{name}: {len(made)} surahs, {sum(made.values()) / 1e6:.0f} MB")
    ours = {entry["id"] for entry in entries}
    result = json.loads(Path(online).read_text(encoding="utf-8")) if online else \
        {"schemaVersion": 1, "reciters": []}
    result["reciters"] = [r for r in result["reciters"] if r["id"] not in ours] + entries
    ARCHIVES.mkdir(parents=True, exist_ok=True)
    (ARCHIVES / "availability.json").write_text(
        json.dumps(result, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("what", choices=["voix", "wolof", "coller", "archives",
                                         "listes", "catalogue"])
    parser.add_argument("rest", nargs="*")
    parser.add_argument("--versets", nargs="+", default=[])
    parser.add_argument("--egaliser", type=float, default=0.0)
    parser.add_argument("--dossier", help="another folder name, to compare settings")
    parser.add_argument("--en-ligne", help="the availability.json online, to add to")
    args = parser.parse_args()
    rest = list(args.rest)
    if args.what == "catalogue":
        return catalogue(args.en_ligne)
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
            prepare(voice, surah, ayahs, voice_source,
                    lambda key: recitation(key, voice), args.egaliser,
                    args.dossier or voice)
        elif args.what == "wolof":
            prepare(WOLOF, surah, ayahs, wolof_source,
                    lambda key: graph(CUTS[str(key[0])]["versets"][str(key[1])]["wolof"]),
                    args.egaliser, WOLOF)
        elif args.what == "archives":
            archive(voice, surah, ayahs)
        elif args.what == "listes":
            listing(voice, surah, ayahs)
        else:
            join(args.dossier or voice, surah, ayahs)


if __name__ == "__main__":
    main()
