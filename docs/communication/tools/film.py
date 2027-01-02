#!/usr/bin/env python3
"""Join filmed people, passages of the app and a closing card into one video.

  film.py videos/lancement/film.json          the whole film
  film.py videos/lancement/film.json b        the same one with the other opening

film.json: `sortie` (the name of the video) and `suite`, the parts in order. Each part has a `duree`, in seconds, and is one of:
  visage   a raw video, from `debut` seconds in it. While the file is not there, a card keeps its place, with its `nom`.
           `textes`: [[second, words]…], the subtitles. [brackets] are gold, | goes to the next line.
           `cadre`: [left, top, size], the part of the picture to keep, each from 0 to 1. iPhone HDR colours are converted once, next to the
           raw file, in `pret/`.
  ecran    a passage made by tutoriel.mjs. `mention`: a small line under the phone, from `mention_de` seconds on.
  carte    the closing card: its lines, the first one large.
Any part can have `voix`, a voice recorded alone: `a` is when it starts in the part, `voix_debut` and `voix_duree` what is kept of the file.
Every voice is cleaned a little and brought to the level of the recitations. `b` replaces fields in the other opening.
Needs Google Chrome (it draws the words) and ffmpeg.
"""
import html
import json
import pathlib
import re
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor

TOOLS = pathlib.Path(__file__).resolve().parent
REPO = TOOLS.parents[2]
LOUDNESS = -15.5
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
STYLE = """
@font-face { font-family: Poppins; font-weight: 500; src: url(%(fonts)s/Poppins-Medium.ttf); }
@font-face { font-family: Poppins; font-weight: 600; src: url(%(fonts)s/Poppins-SemiBold.ttf); }
@font-face { font-family: Poppins; font-weight: 700; src: url(%(fonts)s/Poppins-Bold.ttf); }
* { margin: 0; box-sizing: border-box; } body { width: 1080px; height: 1920px; overflow: hidden; font-family: Poppins; color: #fff; text-align: center; }
em { font-style: normal; color: #FFE08F; }
.green { background: radial-gradient(760px 980px at 540px 1040px, #0C7365 0%%, #035A4F 45%%, #004A41 78%%); }
.said { position: absolute; left: 50px; right: 50px; top: 1320px; } .said span { display: inline-block; padding: 22px 38px; border-radius: 34px;
  background: rgba(0,74,65,.90); font-weight: 700; font-size: 60px; line-height: 1.28; }
.note { position: absolute; left: 40px; right: 40px; top: 1846px; font-weight: 600; font-size: 34px; color: #F6F2EA; }
.place { position: absolute; inset: 150px 90px 720px; border: 6px dashed rgba(255,224,143,.65); border-radius: 60px; display: flex; flex-direction: column;
  align-items: center; justify-content: center; gap: 26px; } .place b { font-size: 84px; } .place i { font-style: normal; font-weight: 500; font-size: 46px; color: #F6F2EA; }
.end { position: absolute; inset: 0; display: flex; flex-direction: column; align-items: center; justify-content: center; }
.end img { width: 300px; border-radius: 68px; box-shadow: 0 40px 80px rgba(0,22,18,.45); margin-bottom: 70px; }
.end p { font-weight: 600; font-size: 50px; line-height: 1.5; color: #F6F2EA; } .end p:nth-of-type(1) { font-weight: 700; font-size: 96px; color: #fff; }
""" % {"fonts": (REPO / "fonts").as_uri()}


def ffmpeg(*parts):
    """Run ffmpeg. It can rarely stall for good while it does nothing: it is then stopped and started once more."""
    command = ["ffmpeg", "-nostdin", "-v", "error", "-y", *map(str, parts)]
    try:
        subprocess.run(command, check=True, timeout=60)
    except subprocess.TimeoutExpired:
        subprocess.run(command, check=True, timeout=120)


def standard_colours(path):
    """The same take in ordinary colours: Apple's own converter, since ffmpeg turns the HDR of an iPhone orange."""
    found = subprocess.run(["ffprobe", "-v", "error", "-select_streams", "v:0", "-show_entries", "stream=color_transfer", "-of", "csv=p=0", path],
                           capture_output=True, text=True, check=True).stdout
    if "arib-std-b67" not in found and "smpte2084" not in found:
        return path
    ready = path.parent / "pret" / f"{path.stem}.mov"
    if not ready.exists():
        ready.parent.mkdir(exist_ok=True)
        subprocess.run(["avconvert", "--source", path, "--output", ready, "--preset", "Preset3840x2160", "--replace"], check=True, capture_output=True)
    return ready


def voice(path, start, length, target):
    """These seconds of a voice: less background noise, and as loud as the recitations."""
    clean = f"atrim={start}:{start + length},asetpts=PTS-STARTPTS,highpass=f=80,afftdn=nr=10:nf=-45,aformat=channel_layouts=stereo"
    measure = subprocess.run(["ffmpeg", "-nostdin", "-hide_banner", "-i", path, "-vn", "-af", f"{clean},ebur128", "-f", "null", "-"],
                             capture_output=True, text=True, check=True).stderr
    gain = LOUDNESS - float(re.findall(r"I:\s+(-?[\d.]+) LUFS", measure)[-1])
    ffmpeg("-i", path, "-vn", "-af", f"{clean},volume={gain:.1f}dB,alimiter=limit=0.89:level=false,afade=in:d=0.04,afade=out:st={length - 0.08}:d=0.08",
           "-ar", 44100, target)
    return target


def rich(text):
    """[gold], a new line at each |, and the French spaces before ? ! : » and after «."""
    text = re.sub(r" ([?!:»])", "\u00a0\\1", html.escape(text, quote=False)).replace("« ", "«\u00a0")
    return text.replace("[", "<em>").replace("]", "</em>").replace("|", "<br>")


def draw(body, target, background=""):
    """A picture of these words, transparent around them."""
    page = target.with_suffix(".html")
    page.write_text(f'<!doctype html><meta charset="utf-8"><style>{STYLE}</style><body class="{background}">{body}')
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--window-size=1080,1920", "--default-background-color=00000000",
                    f"--user-data-dir={target.parent / ('chrome-' + target.stem)}", "--no-first-run", "--virtual-time-budget=2000", f"--screenshot={target}", page.as_uri()],
                   check=True, capture_output=True)
    return target


def part(item, folder, work, name):
    """One part of the film, as a file with the same format as the others."""
    length, layers, spoken = item["duree"], [], None
    if "ecran" in item:
        path = folder / item["ecran"] / f"{pathlib.Path(item['ecran']).name}.mp4"
        inputs, base = ["-i", path], "fps=60"
        if item.get("mention"):
            layers = [(item.get("mention_de", 0), length, draw(f'<p class="note">{rich(item["mention"])}</p>', work / f"{name}-note.png"))]
    elif "visage" in item:
        path = folder / item["visage"]
        if path.exists():
            left, top, size = item.get("cadre", [0, 0, 1])
            spoken = voice(path, item.get("debut", 0), length, work / f"{name}-voix.wav")
            inputs = ["-ss", item.get("debut", 0), "-i", standard_colours(path)]
            base = (f"crop=iw*{size}:ih*{size}:iw*{left}:ih*{top},scale=1080:1920:force_original_aspect_ratio=increase:flags=lanczos,crop=1080:1920,"
                    f"{item.get('image', 'null')},fps=60")
        else:
            card = draw(f'<div class="place"><b>{rich(item["nom"])}</b><i>Toi, face caméra</i><i>{length} secondes</i></div>', work / f"{name}-place.png", "green")
            inputs, base = ["-loop", 1, "-framerate", 60, "-t", length, "-i", card], "null"
        starts = [start for start, _ in item["textes"]] + [length]
        layers = [(start, starts[index + 1], draw(f'<p class="said"><span>{rich(text)}</span></p>', work / f"{name}-{index}.png"))
                  for index, (start, text) in enumerate(item["textes"])]
    else:
        lines = "".join(f"<p>{rich(line)}</p>" for line in item["carte"])
        card = draw(f'<div class="end"><img src="{(REPO / "assets/icon/app_icon.png").as_uri()}">{lines}</div>', work / f"{name}-carte.png")
        inputs, base = ["-loop", 1, "-framerate", 60, "-t", length, "-i", draw("", work / f"{name}-fond.png", "green")], "null"
        layers = [(0, length, card)]
    silent = "-loop" in inputs or spoken
    chain, last = f"[0:v]{base},setsar=1,format=yuv420p[v0];", "v0"
    for index, (start, end, picture) in enumerate(layers, 1):
        inputs += ["-loop", 1, "-framerate", 60, "-t", length, "-i", picture]
        fade = "format=rgba,fade=in:st=0:d=0.45:alpha=1," if "carte" in item else ""
        chain += f"[{index}:v]{fade}setpts=PTS-STARTPTS[p{index}];[{last}][p{index}]overlay=enable='between(t,{start},{end - 0.001})'[v{index}];"
        last = f"v{index}"
    count = len(layers) + 1
    inputs += ["-f", "lavfi", "-i", f"anullsrc=r=44100:cl=stereo:d={length}"]
    heard = [f"[{count}:a]"] + ([] if silent else ["[0:a]"])
    if item.get("voix") and (folder / item["voix"]).exists():
        spoken = voice(folder / item["voix"], item.get("voix_debut", 0), item.get("voix_duree", length - item.get("a", 0)), work / f"{name}-voix.wav")
    if spoken:
        inputs += ["-i", spoken]
        chain += f"[{count + 1}:a]aresample=44100,aformat=channel_layouts=stereo,adelay={round(item.get('a', 0) * 1000)}:all=1,apad[voix];"
        heard.append("[voix]")
    chain += f"{''.join(heard)}amix=inputs={len(heard)}:duration=first:normalize=0[son]"
    target = work / f"{name}.mkv"
    ffmpeg(*inputs, "-filter_complex", chain, "-map", f"[{last}]", "-map", "[son]", "-t", length, "-r", 60, "-c:v", "libx264", "-preset", "medium", "-crf", 17,
           "-pix_fmt", "yuv420p", "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709", "-c:a", "pcm_s16le", "-ar", 44100, target)
    return target


def main(name, other=""):
    path = pathlib.Path(name).resolve()
    plan = json.loads(path.read_text())
    items = [{**item, **item.get(other, {})} if other else item for item in plan["suite"]]
    output = path.parent / (plan["sortie"] if not other else plan["sortie"].replace(".mp4", f"-debut-{other}.mp4"))
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as place:
        work = pathlib.Path(place)
        with ThreadPoolExecutor(3) as pool:  # Three at a time: more would only make the computer slower.
            parts = list(pool.map(lambda numbered: part(numbered[1], path.parent, work, f"{numbered[0]:02d}"), enumerate(items)))
        (work / "liste.txt").write_text("".join(f"file '{part}'\n" for part in parts))
        ffmpeg("-f", "concat", "-safe", 0, "-i", work / "liste.txt", "-c:v", "copy", "-c:a", "aac", "-b:a", "160k", "-movflags", "+faststart", output)
    missing = [item["nom"] for item in items if "visage" in item and not (path.parent / item["visage"]).exists()]
    print(f"{output} : {sum(item['duree'] for item in items):.1f} s" + (f", à filmer : {', '.join(missing)}" if missing else ""))


if __name__ == "__main__":
    main(*sys.argv[1:])
