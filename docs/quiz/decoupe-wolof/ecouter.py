#!/usr/bin/env python3
"""Builds a page in extraits/: one verse at a time, a few buttons to judge it.

The French translation is shown rather than the Arabic: Saliou checks the meaning
with it. The page holds its own sound, so it opens without a server and sends nothing.
Run voix.py conclude first.

  ecouter.py [--sample 100] [--seed 1] [--kind sure] [--surahs 78-114]
             [--add borrowed:50] [--also other-cuts.json]
"""
import argparse
import base64
import json
import random
import subprocess
import tempfile
import zlib
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from couper import AUDIO, HERE, LISTEN, ONE_EAR
from voix import KEPT_KINDS, STATE, reference

FRENCH = HERE.parent / "textes" / "hamidullah-fr-quranai.json"
BEFORE, AFTER = 2.0, 2.5  # seconds around the cut in the second sound


def sound(path, passages, rate="40k"):
    """These passages as one small mp3. Read from the start of the file, because
    jumping into an mp3 loses its first 50 ms."""
    cuts = "".join(f"[0:a]{ONE_EAR},atrim={a:.3f}:{b:.3f},asetpts=PTS-STARTPTS[p{i}];"
                   for i, (a, b) in enumerate(passages))
    names = "".join(f"[p{i}]" for i in range(len(passages)))
    # A real file, not a pipe: ffmpeg goes back to its start to write how much silence
    # the encoder added, and players then skip it (50 ms).
    with tempfile.NamedTemporaryFile(suffix=".mp3") as out:
        done = subprocess.run(
            ["ffmpeg", "-v", "error", "-y", "-i", str(path), "-filter_complex",
             f"{cuts}{names}concat=n={len(passages)}:v=0:a=1,aresample=24000[out]",
             "-map", "[out]", "-ac", "1", "-b:a", rate, out.name], capture_output=True)
        made = out.read()
    if done.returncode or not made:
        raise SystemExit(f"{path.name}: {done.stderr.decode()[-300:]}")
    return "data:audio/mpeg;base64," + base64.b64encode(made).decode()


def card(job):
    key, row, text = job
    surah, ayah = (int(n) for n in key.split(":"))
    path = AUDIO / f"{surah:03d}" / f"{surah:03d}-{ayah:03d}.mp3"
    passages = [(a / 1000, b / 1000) for a, b in row["segments"]]
    cut, end = passages[0]
    return {"key": key, "text": text, "wolof": sound(path, passages),
            "around": sound(path, [(max(0.0, cut - BEFORE), min(end, cut + AFTER))])}


PAGE = """<!DOCTYPE html>
<html lang="fr"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Écoute des coupes</title>
<style>
:root{color-scheme:light dark;--bg:#f6f4ee;--ink:#1d2a26;--soft:#5f6f69;--card:#fff;--line:#d9d5c8;--main:#0f6b57}
@media(prefers-color-scheme:dark){:root{--bg:#121816;--ink:#eef2ef;--soft:#a3b1ab;--card:#1c2421;--line:#33403b;--main:#2f9a80}}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.5 system-ui,sans-serif}
main{max-width:560px;margin:0 auto;padding:20px 16px 40px}
.top{display:flex;justify-content:space-between;color:var(--soft)}
.card{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:20px;margin:12px 0;text-align:center}
h1{font-size:22px;margin:0 0 8px}
.fr{font-size:19px;line-height:1.5;margin:0 0 16px;max-height:40vh;overflow:auto}
button{font:inherit;font-weight:600;min-height:52px;width:100%;border-radius:12px;border:1px solid var(--line);background:var(--card);color:var(--ink);padding:10px 14px;cursor:pointer;margin-top:10px}
button:focus-visible{outline:3px solid var(--main);outline-offset:2px}
.main{background:var(--main);border-color:var(--main);color:#fff}
.on{outline:3px solid var(--main)}
.link{border:0;background:none;color:var(--soft);font-weight:500;min-height:44px}
.row{display:flex;gap:10px}
p{margin:14px 0 4px}
textarea{width:100%;min-height:120px;font:15px/1.5 ui-monospace,monospace;border-radius:12px;border:1px solid var(--line);background:var(--card);color:var(--ink);padding:12px}
</style>
<main>
<div class="top"><span id="place"></span><span id="count"></span></div>
<div class="card">
<h1 id="name"></h1>
<div class="fr" id="text"></div>
<button class="main" id="play">Écouter le wolof</button>
<button id="around">Écouter 2 secondes plus tôt</button>
</div>
<p>Le wolof seul, qu'as-tu entendu ?</p>
<button data-v="bon">C'est bon</button>
<button data-v="coupe">Le début manque</button>
<button data-v="arabe">On entend l'arabe</button>
<button data-v="autre">Ce n'est pas ce verset</button>
<div class="row"><button class="link" id="back">Précédent</button><button class="link" id="skip">Passer</button></div>
<p>Résultat à envoyer à Claude :</p>
<textarea id="out" readonly></textarea>
<button id="copy">Copier le résultat</button>
</main>
<script>
const V=__DATA__,ID="__ID__",$=i=>document.getElementById(i),player=new Audio();
let at=0,said={};
try{said=JSON.parse(localStorage.getItem(ID))||{}}catch(e){}
const next=V.findIndex(v=>!said[v.key]);at=next<0?0:next;
function play(src){player.pause();player.src=src;player.play().catch(()=>{})}
function list(k){return V.filter(v=>said[v.key]===k).map(v=>v.key)}
function show(){
 const v=V[at],n=Object.keys(said).length;
 $("place").textContent=`Verset ${at+1} sur ${V.length}`;$("count").textContent=`${n} jugé${n>1?"s":""}`;
 $("name").textContent="Sourate "+v.key.replace(":",", verset ");$("text").textContent=v.text;
 document.querySelectorAll("[data-v]").forEach(b=>b.classList.toggle("on",said[v.key]===b.dataset.v));
 const l=k=>list(k).join(", ")||"aucun";
 $("out").value=`Bons : ${l("bon")}\\nDébut manquant : ${l("coupe")}\\nArabe entendu : ${l("arabe")}\\nAutre verset : ${l("autre")}`;
}
function go(i,sound){at=Math.max(0,Math.min(V.length-1,i));show();player.pause();if(sound)play(V[at].wolof)}
$("play").onclick=()=>play(V[at].wolof);
$("around").onclick=()=>play(V[at].around);
$("back").onclick=()=>go(at-1,true);
$("skip").onclick=()=>go(at+1,true);
document.querySelectorAll("[data-v]").forEach(b=>b.onclick=()=>{
 said[V[at].key]=b.dataset.v;try{localStorage.setItem(ID,JSON.stringify(said))}catch(e){}
 if(at<V.length-1)go(at+1,true);else{player.pause();show()}
});
$("copy").onclick=async()=>{
 $("out").select();let ok=false;
 try{await navigator.clipboard.writeText($("out").value);ok=true}catch(e){try{ok=document.execCommand("copy")}catch(e){}}
 $("copy").textContent=ok?"Copié":"Sélectionné : fais Copier";setTimeout(()=>$("copy").textContent="Copier le résultat",2500);
};
show();
</script>
</html>
"""


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawTextHelpFormatter)
    parser.add_argument("--sample", type=int, default=100)
    parser.add_argument("--seed", type=int, default=1)
    parser.add_argument("--kind", default="sure", choices=["sure", "likely", "accepted", "borrowed",
                                                          "listen", "pieces"])
    parser.add_argument("--surahs", default="1-114")
    parser.add_argument("--add", nargs="*", default=[], metavar="KIND:COUNT")
    parser.add_argument("--page", default="ecoute", help="name of the page's file")
    parser.add_argument("--also", help="file of other cuts to judge")
    options = parser.parse_args()
    first, last = (int(n) for n in options.surahs.split("-"))
    heard = reference()
    texts = json.loads(FRENCH.read_text(encoding="utf-8"))["versets"]
    state = json.loads(STATE.read_text())
    keys = [k for k, r in state.items() if k not in heard and (
                r["final"] == options.kind
                or options.kind == "accepted" and r["final"] in KEPT_KINDS)
            and first <= int(k.split(":")[0]) <= last]
    # Drawn at random and left in that order: stopping early is still a fair draw.
    drawn = random.Random(options.seed).sample(keys, min(options.sample, len(keys)))
    jobs = [(k, state[k], texts[k]) for k in drawn]
    for extra in options.add:  # some of another kind, from any surah: borrowed:50
        kind, count = extra.split(":")
        more = [k for k, r in state.items() if r["final"] == kind and k not in heard]
        more = random.Random(options.seed).sample(more, min(int(count), len(more)))
        jobs += [(k, state[k], texts[k]) for k in more]
    random.Random(options.seed).shuffle(jobs)
    if options.also:  # other cuts to judge: {"1:4": [[start, end]]}, mixed in
        more = json.loads(Path(options.also).read_text(encoding="utf-8"))
        jobs += [(k, {**state[k], "segments": cut}, texts[k]) for k, cut in more.items()]
        random.Random(options.seed).shuffle(jobs)
    with ThreadPoolExecutor(8) as pool:
        cards = list(pool.map(card, jobs))
    LISTEN.mkdir(exist_ok=True)
    # The name changes with the cuts: an old answer never sticks to a new cut.
    mark = zlib.crc32(json.dumps([(k, r["segments"]) for k, r, _ in jobs]).encode())
    name = f"ecoute-{options.kind}-{options.surahs}-{options.seed}-{mark:08x}"
    page = PAGE.replace("__ID__", name).replace(
        "__DATA__", json.dumps(cards, ensure_ascii=False).replace("</", "<\\/"))
    target = LISTEN / f"{options.page}.html"
    target.write_text(page, encoding="utf-8")
    if target.stat().st_size > 20e6:
        print("over 20 MB: the app's own viewer will refuse this page, draw fewer verses")
    print(f"{target.relative_to(HERE)}: {len(cards)} verses, "
          f"{target.stat().st_size / 1e6:.1f} MB, first ones {drawn[:8]}")


if __name__ == "__main__":
    main()
