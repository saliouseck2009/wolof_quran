#!/usr/bin/env python3
"""Prepares the audio of the reciters: one mp3 per verse, that the app can put
end to end with the Wolof of the imam. Needs Python 3 and ffmpeg.

  preparer.py voix NAME 1 36          fichiers/NAME/001/001-001.mp3 …
  preparer.py wolof 1 36              fichiers/wolof-imamsarr/001/001-001.mp3 …
  preparer.py wolof --serie 22k 1 36  fichiers/wolof-imamsarr-22k/…, at the format and
                                      the volume of Al-Husary (husary.json)
  preparer.py coller NAME 1 36        fichiers/NAME+wolof/… as the app will do it.
                                      For the voices of Quran Foundation, from
                                      sources/husary/001001.mp3 … to be deleted
                                      within a week: their terms

  preparer.py archives NAME 1 36      fichiers/archives/NAME/001.zip …
  preparer.py listes NAME 1 36        fichiers/listes/NAME/001.json …: size, CRC and
                                      length of each file, for a voice kept as one
                                      file per verse on another platform
  preparer.py catalogue               fichiers/archives/availability.json, from the
                                      archives made and voix.json: never by hand

Without a surah: all of them. `--versets 2:1 2:282` takes only these verses.
`--egaliser 0.5` also brings the verses of a surah closer to each other.

Every file of a series has the same format, 44.1 kHz mono at a constant 64 kbit/s
unless said otherwise, where no frame borrows bytes from another (no bit
reservoir): two of them put end to end are a right mp3. They carry no header at
all: an « Info » frame gives the length of its own file, and a player would
believe it for the two together.

The voices of Quran Foundation are never prepared, nor kept, nor published here:
the phone takes them from their site. Only our Wolof is made to fit Al-Husary; the
app itself fits it to the five others, which are in stereo (`coller.dart`).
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
from typing import NamedTuple

HERE = Path(__file__).resolve().parent
CUTTING = HERE.parent / "decoupe-wolof"
sys.path.insert(0, str(CUTTING))
from couper import AUDIO, ONE_EAR, verses  # noqa: E402
from isoler import CUTS, graph  # noqa: E402

SOURCES, OUT = HERE / "sources", HERE / "fichiers"
ARCHIVES, LISTS = OUT / "archives", OUT / "listes"
RELEASES = "https://github.com/saliouseck2009/wolof_quran_content/releases/download"
WOLOF = "wolof-imamsarr"
WORKERS = 3


class Format(NamedTuple):
    """`head`: the last three bytes of a frame header, padding and the bits a
    player ignores left out."""
    rate: int
    channels: int
    kbps: int
    samples: int  # in a frame
    head: tuple

    def options(self):
        return ["-ac", str(self.channels), "-ar", str(self.rate), "-c:a", "libmp3lame",
                "-b:a", f"{self.kbps}k", "-reservoir", "0", "-write_xing", "0",
                "-id3v2_version", "0", "-map_metadata", "-1", "-f", "mp3"]


OURS = Format(44100, 1, 64, 1152, (0xFA, 0x50, 3))
FORMATS = {"wolof-imamsarr-22k": Format(22050, 2, 64, 576, (0xF2, 0x80, 1))}
# The only verses of Al-Husary in another format (all 6,236 were looked at).
OTHER = Format(44100, 2, 128, 1152, (0xFA, 0x90, 1))
OTHERS = {"wolof-imamsarr-22k": {(6, 134), (6, 158), (26, 227), (52, 49)}}
# Seconds of silence before the Wolof: we cannot add any to their files, and some
# end with the last letter.
LEAD = {"wolof-imamsarr-22k": 0.3}
# Whose volume, surah by surah, the Wolof takes. Beyond these, it is not followed.
VOLUME_OF = {"wolof-imamsarr-22k": "husary.json"}
VOLUMES = (-22.0, -14.0)
# The Wolof that goes with a voice of Quran Foundation, when it is not the common one.
SERIES_OF = {"husary": "wolof-imamsarr-22k"}
# Ash-Shuraym: the app holds the Wolof of these, at the format of Al-Husary.
SPARES = {(78, 40), (91, 14), (91, 15)}
# The Wolof takes the volume of the others, surah by surah, in steps of 1.5 dB. It is
# never made louder than it is: its peaks would be cut. The same sound in both ears
# counts 3 dB more than in mono, where LOUDNESS is measured.
GAIN_STEP, IN_STEREO = 1.5, 3.0


LOUDNESS = -16.0  # LUFS, close to what the Wolof already has
PEAK = 0.89  # -1 dB
REST = 0.45  # seconds between the recitation and what follows
QUIET = "-50dB"

# Seconds to take off the end of a source: a stray sound after the voice.
STRAY = {}

# The basmala opens the surahs, but the first (it is its verse 1) and the ninth.
BASMALA = (1, 1)
WITHOUT_BASMALA = (1, 9)


def is_wolof(folder):
    return folder == WOLOF or folder in FORMATS


def format_of(folder, surah, ayah):
    return OTHER if (surah, ayah) in OTHERS.get(folder, ()) else FORMATS.get(folder, OURS)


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
    return (f"[0:a]pan=mono|c0=0.5*c0+0.5*c1,aresample={OURS.rate},{cut}{trim.format(0.05)},"
            f"areverse,{trim.format(0.15)},afade=t=in:d=0.02,areverse,"
            f"apad=pad_dur={REST - 0.15}[o]")


def voice_source(reciter, surah, ayah):
    return SOURCES / reciter / f"{surah:03d}{ayah:03d}.mp3"


def wolof_source(_, surah, ayah):
    path = AUDIO / f"{surah:03d}" / f"{surah:03d}-{ayah:03d}.mp3"
    if path.stat().st_size != CUTS[str(surah)]["versets"][str(ayah)]["octets"]:
        raise SystemExit(f"{path.name}: the audio is no longer the one that was measured")
    return path


def loudness_of(folder, surah):
    if folder not in VOLUME_OF:
        return LOUDNESS
    levels = json.loads((HERE / VOLUME_OF[folder]).read_text(encoding="utf-8"))["lufs"]
    return max(VOLUMES[0], min(VOLUMES[1], levels[str(surah)]))


def gains(measures, even, target):
    """What each verse needs, in dB. The whole surah is brought to `target`; `even`
    is the share of the difference with its surah that a verse loses."""
    known = [(level, length) for level, length in measures.values() if level]
    total = sum(length for _, length in known)
    # The mean power: what a loudness meter gives for the surah in one piece.
    power = sum(10 ** (level / 10) * length for level, length in known) / total
    surah = 10 * math.log10(power)
    out = {}
    for ayah, (level, _) in measures.items():
        apart = max(-8.0, min(8.0, surah - (level or surah)))
        out[ayah] = target - surah + even * apart
    return out


def prepare(name, surah, ayahs, source_of, filters_of, even, folder):
    """Writes the verses of one surah, and returns what was measured."""
    target = OUT / folder / f"{surah:03d}"
    target.mkdir(parents=True, exist_ok=True)
    lead = f",adelay={round(LEAD[folder] * 1000)}:all=1" if folder in LEAD else ""
    jobs = {a: (source_of(name, surah, a), filters_of((surah, a))) for a in ayahs}
    if name != WOLOF and surah not in WITHOUT_BASMALA and 1 in ayahs:
        jobs[0] = (source_of(name, *BASMALA), filters_of(BASMALA))
    with ThreadPoolExecutor(WORKERS) as pool:
        measures = dict(zip(jobs, pool.map(lambda job: loudness(*job), jobs.values())))
        gain = gains(measures, even, loudness_of(folder, surah))

        def write(ayah):
            source, filters = jobs[ayah]
            form = format_of(folder, surah, ayah)
            # Resampled here, on an even clock: left to the encoder, ffmpeg 8.0 drops
            # up to two seconds of sound where the silences were cut.
            end = f",asetpts=N/SR/TB,aresample={form.rate}{lead}"
            path = target / f"{surah:03d}-{ayah:03d}.mp3"
            ffmpeg("-i", str(source), "-filter_complex",
                   f"{filters};[o]volume={gain[ayah]:.2f}dB,"
                   f"alimiter=limit={PEAK}:level=disabled:attack=2:release=50{end}[g]",
                   "-map", "[g]", *form.options(), str(path))
            check(path, form)

        list(pool.map(write, jobs))
    levels = [level for level, _ in measures.values() if level]
    print(f"{folder} {surah}: {len(jobs)} files, "
          f"{sum(length for _, length in measures.values()):.0f} s, "
          f"was {statistics.median(levels):.1f} LUFS "
          f"({min(levels):.1f} to {max(levels):.1f})", flush=True)


def frames(data, form=OURS):
    """Sizes of the frames of a file made here. Raises on anything else."""
    second, third, mode = form.head
    sizes, at = [], 0
    while at < len(data):
        head = data[at:at + 4]
        if len(head) < 4 or head[0] != 0xFF or head[1] & 0xFE != second or \
                head[2] & 0xFC != third or head[3] >> 6 != mode:
            raise ValueError(f"not a frame of the right format at byte {at}")
        side = at + (4 if head[1] & 1 else 6)
        # 9 bits in MPEG 1, 8 in MPEG 2.
        if data[side] or (form.samples == 1152 and data[side + 1] >> 7):
            raise ValueError(f"the frame at byte {at} borrows from another")
        size = form.samples // 8 * form.kbps * 1000 // form.rate + (head[2] >> 1 & 1)
        # 17 bytes in MPEG 1 mono and MPEG 2 stereo.
        tag = side + (32 if form.samples == 1152 and form.channels == 2 else 17)
        if data[tag:tag + 4] in (b"Xing", b"Info"):
            raise ValueError("an info frame")
        sizes.append(size)
        at += size
    if at != len(data):
        raise ValueError("the last frame is cut")
    return sizes


def check(path, form=OURS):
    try:
        return len(frames(path.read_bytes(), form)) * form.samples / form.rate
    except ValueError as error:
        raise SystemExit(f"{path}: {error}")


def foundation_sound(data):
    """A file of Quran Foundation without its « Info » frame, as `Mp3Sound` of the
    app gives it. Their frames borrow bytes, which changes nothing: ours do not."""
    size = 72 * 64 * 1000 // 22050 + (data[2] >> 1 & 1)
    if data[:2] != b"\xff\xf3" or data[21:25] not in (b"Info", b"Xing"):
        raise SystemExit("not the format of Al-Husary")
    return data[size:]


def is_foundation(voice):
    return "verseUrl" in json.loads((HERE / "voix.json").read_text(encoding="utf-8")).get(voice, {})


def wolof_gain(voice, surah):
    """`wolofGain` of the catalogue, see `Mp3Joint` of the app."""
    level = json.loads((HERE / f"{voice}.json").read_text(encoding="utf-8"))["lufs"][str(surah)]
    steps = (max(VOLUMES[0], level) - LOUDNESS - IN_STEREO) / GAIN_STEP
    return min(0, math.floor(steps + 0.5))


def join_in_app(voice, surah, ayahs, target):
    args = []
    for ayah in ayahs:
        name = f"{surah:03d}-{ayah:03d}.mp3"
        wolof = HERE.parents[2] / "assets" / "audio" / f"wolof-22k-{name}" \
            if voice == "shuraym" and (surah, ayah) in SPARES else OUT / WOLOF / f"{surah:03d}" / name
        args += [voice_source(voice, surah, ayah), wolof, target / name, wolof_gain(voice, surah)]
    subprocess.run(["fvm", "dart", "run", HERE / "coller.dart", *map(str, args)],
                   cwd=HERE.parents[2], check=True)


def join(voice, surah, ayahs):
    """What the app does: the bytes of the recitation, then those of the Wolof."""
    target = OUT / f"{voice}+wolof" / f"{surah:03d}"
    target.mkdir(parents=True, exist_ok=True)
    if voice in SERIES_OF:
        for ayah in ayahs:
            wolof = OUT / SERIES_OF[voice] / f"{surah:03d}" / f"{surah:03d}-{ayah:03d}.mp3"
            (target / wolof.name).write_bytes(
                foundation_sound(voice_source(voice, surah, ayah).read_bytes()) + wolof.read_bytes())
        return print(f"{voice}+wolof {surah}: joined", flush=True)
    if is_foundation(voice):
        join_in_app(voice, surah, ayahs, target)
        return print(f"{voice}+wolof {surah}: joined", flush=True)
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
    if not is_wolof(voice) and surah not in WITHOUT_BASMALA:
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
                                       "ms": round(check(folder / name, format_of(voice, surah, int(name[4:7]))) * 1000)}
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
            check(folder / name, format_of(voice, surah, int(name[4:7])))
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
        if "verseUrl" in voice:
            weights = json.loads((HERE / f"{name}.json").read_text(encoding="utf-8"))
            made = {int(s): bytes for s, bytes in weights["bytes"].items()}
        else:
            made = {int(p.stem): p.stat().st_size for p in (ARCHIVES / name).glob("*.zip")}
        if not made:
            continue
        entry = {"id": name, "name": voice["name"], "arabicName": voice["arabicName"],
                 "content": voice["content"]}
        if voice["content"] == "arabic":
            entry["allowVideoExport"] = voice["allowVideoExport"]
        if "verseUrl" in voice:
            entry |= {"layout": "foundation", "verseUrl": voice["verseUrl"]}
        else:
            entry["baseUrl"] = f"{RELEASES}/{voice['release']}"
        entry |= {"catalogVersion": voice["catalogVersion"],
                  "availableSurahs": sorted(made),
                  "surahs": {str(s): {"bytes": made[s],
                                      "version": voice["corrected"].get(str(s), 1)}
                             for s in sorted(made)}}
        if "verseUrl" in voice and name not in SERIES_OF:
            for s, surah in entry["surahs"].items():
                if gain := wolof_gain(name, int(s)):
                    surah["wolofGain"] = gain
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
    parser.add_argument("--serie", choices=[name.removeprefix(f"{WOLOF}-") for name in FORMATS],
                        help="the Wolof at the format of another voice")
    parser.add_argument("--dossier", help="another folder name, to compare settings")
    parser.add_argument("--en-ligne", help="the availability.json online, to add to")
    args = parser.parse_args()
    rest = list(args.rest)
    if args.what == "catalogue":
        return catalogue(args.en_ligne)
    series = f"{WOLOF}-{args.serie}" if args.serie else WOLOF
    voice = series if args.what == "wolof" else rest.pop(0)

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
                    args.egaliser, series)
        elif args.what == "archives":
            archive(voice, surah, ayahs)
        elif args.what == "listes":
            listing(voice, surah, ayahs)
        else:
            join(args.dossier or voice, surah, ayahs)


if __name__ == "__main__":
    main()
