#!/usr/bin/env python3
"""Builds pages/ecoute-<reciter>.html: what Saliou listens to before a voice is
published: the verses that verifier.py leaves to a person, the ordinary ones, or
two settings of the volume on the same passages.

The French translation is shown rather than the Arabic. The page holds its own
sound, the very bytes that the app will play, so it opens without a server and
sends nothing. Run preparer.py first, `voix` then `coller`:

  ecouter.py basfar Basfar --versets 61:11 61:12
  ecouter.py basfar Basfar --reglage basfar-egal      compares with another folder
  ecouter.py husary Al-Husary                         ten verses, joined to the new Wolof
"""
import argparse
import base64
import json
import subprocess
import zlib
from pathlib import Path

from preparer import (HERE, OUT, SERIES_OF, foundation_sound, frames,
                      is_foundation, voice_source)

FRENCH = HERE.parent / "textes" / "hamidullah-fr-quranai.json"
# Neighbours of very different volumes. Verse 0 is the basmala.
PASSAGES = [(112, range(0, 5)), (36, range(20, 24))]
# Common ones, then where the Wolof starts at once (36:56, 58, 74), then the longest.
VERSES = ["1:5", "2:1", "36:1", "36:12", "36:56", "36:58", "36:74", "67:1", "9:1", "2:282"]


# Quran Foundation: the pause before the Wolof is all ours (33:49, 74:46), a loud surah
# (78), a quiet one (103), then common verses.
FOUNDATION_VERSES = ["1:5", "2:255", "17:32", "33:49", "36:58", "67:1", "74:46",
                     "78:40", "103:3", "112:1"]


def read(folder, surah, ayah):
    return (OUT / folder / f"{surah:03d}" / f"{surah:03d}-{ayah:03d}.mp3").read_bytes()


def embed(data):
    return "data:audio/mpeg;base64," + base64.b64encode(data).decode()


def joint(reciter, surah, ayah):
    """Seconds of recitation before the Wolof."""
    if reciter in SERIES_OF:
        sound = foundation_sound(voice_source(reciter, surah, ayah).read_bytes())
        return len(sound) / 8000  # 64 kbit/s
    if is_foundation(reciter):
        return float(subprocess.run(
            ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0",
             str(voice_source(reciter, surah, ayah))], capture_output=True, text=True, check=True).stdout)
    return len(frames(read(reciter, surah, ayah))) * 1152 / 44100


def cards(reciter, other, keys):
    texts = json.loads(FRENCH.read_text(encoding="utf-8"))["versets"]
    out = []
    for surah, ayahs in PASSAGES if other else []:
        first = max(1, ayahs[0])
        out.append({
            "key": f"{surah}:{first}-{ayahs[-1]}", "kind": "choix",
            "name": f"Sourate {surah}, versets {first} à {ayahs[-1]}",
            "text": " ".join(texts[f"{surah}:{a}"] for a in ayahs if a),
            "sounds": [embed(b"".join(read(f"{voice}+wolof", surah, a) for a in ayahs))
                       for voice in (reciter, other)]})
    for key in keys:
        surah, ayah = map(int, key.split(":"))
        out.append({
            "key": key, "kind": "verset", "name": f"Sourate {surah}, verset {ayah}",
            "text": texts[key], "sounds": [embed(read(f"{reciter}+wolof", surah, ayah))],
            "joint": joint(reciter, surah, ayah)})
    return out


PAGE = """<!DOCTYPE html>
<html lang="fr"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Écoute de __NAME__</title>
<style>
:root{color-scheme:light dark;--bg:#f6f4ee;--ink:#1d2a26;--soft:#5f6f69;--card:#fff;--line:#d9d5c8;--main:#0f6b57;--on:#dcefe8}
@media(prefers-color-scheme:dark){:root{--bg:#121816;--ink:#eef2ef;--soft:#a3b1ab;--card:#1c2421;--line:#33403b;--main:#2a8a73;--on:#1f3d35}}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.5 system-ui,sans-serif}
main{max-width:560px;margin:0 auto;padding:20px 16px 40px}
.top{display:flex;justify-content:space-between;color:var(--soft)}
.card{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:20px;margin:12px 0}
h1{font-size:22px;margin:0 0 8px}
.fr{margin:0 0 12px;max-height:26vh;overflow:auto}
audio{width:100%;margin-top:12px}
button{font:inherit;font-weight:600;min-height:52px;width:100%;border-radius:12px;border:1px solid var(--line);background:var(--card);color:var(--ink);padding:10px 12px;cursor:pointer}
button:focus-visible{outline:3px solid var(--main);outline-offset:2px}
.main{background:var(--main);border-color:var(--main);color:#fff}
.on{background:var(--on);border-color:var(--main)}
.play.on{outline:2px solid var(--main)}
.grid{display:grid;grid-template-columns:1fr 1fr;gap:10px;margin-top:10px}
.wide{grid-column:1/-1}
.link{border:0;background:none;color:var(--soft);font-weight:500}
p{margin:16px 0 4px}
textarea{width:100%;min-height:150px;font:15px/1.5 ui-monospace,monospace;border-radius:12px;border:1px solid var(--line);background:var(--card);color:var(--ink);padding:12px;margin-bottom:10px}
</style>
<main>
<div class="top"><span id="place"></span><span id="count"></span></div>
<div class="card">
<h1 id="name"></h1>
<div class="fr" id="text"></div>
<div class="grid" id="plays"></div>
<audio id="player" controls preload="auto"></audio>
</div>
<p id="ask"></p>
<div class="grid" id="answers"></div>
<div class="grid"><button class="link" id="back">Précédent</button><button class="main" id="next">Suivant</button></div>
<p>Résultat à envoyer à Claude :</p>
<textarea id="out" readonly></textarea>
<button id="copy">Copier le résultat</button>
</main>
<script>
const V=__DATA__,ID="__ID__",$=i=>document.getElementById(i),player=$("player");
const CHOICES=["Réglage 1","Réglage 2","Pas de différence"],FINE="Rien à dire";
const FAULTS=["Récitateur trop bas","Récitateur trop fort","Pause trop courte","Pause trop longue","Fin de l'arabe coupée","Début du wolof coupé","Son abîmé"];
let at=0,said={};
try{said=JSON.parse(localStorage.getItem(ID))||{}}catch(e){}
const judged=v=>(said[v.key]||[]).length>0;
const first=V.findIndex(v=>!judged(v));at=first<0?0:first;
function button(label,on,click,extra){const b=document.createElement("button");b.textContent=label;b.className=(on?"on ":"")+(extra||"");b.onclick=click;return b}
function play(i,from){
 const src=V[at].sounds[i];
 const go=()=>{player.currentTime=from;player.play().catch(()=>{})};
 if(player.dataset.now===at+"/"+i)go();else{player.dataset.now=at+"/"+i;player.src=src;player.addEventListener("loadedmetadata",go,{once:true})}
}
function answer(label){
 const v=V[at],now=said[v.key]||[];
 if(v.kind==="choix"||label===FINE)said[v.key]=now.includes(label)?[]:[label];
 else said[v.key]=now.includes(label)?now.filter(x=>x!==label):[...now.filter(x=>x!==FINE),label];
 try{localStorage.setItem(ID,JSON.stringify(said))}catch(e){}
 answers();
}
function answers(){
 const v=V[at],now=said[v.key]||[],n=V.filter(judged).length;
 $("count").textContent=`${n} jugé${n>1?"s":""}`;
 $("answers").replaceChildren(...(v.kind==="choix"?CHOICES:[FINE,...FAULTS]).map((l,i)=>
  button(l,now.includes(l),()=>answer(l),(v.kind==="choix"?i===2:i===0)?"wide":"")));
 $("out").value="Écoute de __NAME__\\n"+V.map(v=>`${v.key} : ${(said[v.key]||[]).join(", ")||"pas écouté"}`).join("\\n");
}
function show(){
 const v=V[at];player.pause();
 $("place").textContent=`${at+1} sur ${V.length}`;$("name").textContent=v.name;$("text").textContent=v.text;$("text").scrollTop=0;
 $("ask").textContent=v.kind==="choix"?"Quel volume préfères-tu pour le récitateur ?":"Qu'as-tu entendu ? Plusieurs réponses possibles.";
 $("plays").replaceChildren(...(v.kind==="choix"
  ?[button("Écouter 1",false,()=>play(0,0),"main"),button("Écouter 2",false,()=>play(1,0),"main")]
  :[button("Écouter",false,()=>play(0,0),"main"),button("Passage au wolof",false,()=>play(0,Math.max(0,v.joint-4)))]));
 player.dataset.now=at+"/0";player.src=v.sounds[0];
 $("back").disabled=at===0;$("next").disabled=at===V.length-1;$("next").style.opacity=at===V.length-1?.4:1;
 answers();
}
$("back").onclick=()=>{if(at>0){at--;show()}};
$("next").onclick=()=>{if(at<V.length-1){at++;show();scrollTo(0,0)}};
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
                                     formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("reciter")
    parser.add_argument("name", help="the name to show")
    parser.add_argument("--versets", nargs="+")
    parser.add_argument("--reglage", help="the folder of another setting")
    args = parser.parse_args()
    args.versets = args.versets or (FOUNDATION_VERSES if is_foundation(args.reciter) else VERSES)
    data = json.dumps(cards(args.reciter, args.reglage, args.versets), ensure_ascii=False).replace("</", "<\\/")
    # The name changes with the sound: an old answer never sticks to a new one.
    mark = f"{args.reciter}-{zlib.crc32(data.encode()):08x}"
    page = PAGE.replace("__NAME__", args.name).replace("__ID__", mark).replace("__DATA__", data)
    target = HERE / "pages" / f"ecoute-{args.reciter}.html"
    target.parent.mkdir(exist_ok=True)
    target.write_text(page, encoding="utf-8")
    size = target.stat().st_size / 1e6
    print(f"{target.relative_to(HERE)}: {size:.1f} MB")
    if size > 20:
        print("over 20 MB: the app's own viewer will refuse this page")


if __name__ == "__main__":
    main()
