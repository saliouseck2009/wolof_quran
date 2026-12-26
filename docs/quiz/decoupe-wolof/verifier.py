#!/usr/bin/env python3
"""Builds extraits/verifier-1.html, -2…: one verse at a time, with a proposed cut that
Saliou accepts, replaces, moves or refuses. The pages hold the whole sound of each
verse, open without a server and send nothing. Run proposer.py first.

  verifier.py            the pages, easy verses first
  verifier.py --test     the same with another name, so a trial leaves no answer behind
  verifier.py --file work/other.json --name revoir     other proposals, another page
"""
import argparse
import json
import zlib
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from couper import AUDIO, LISTEN, WORK
from ecouter import FRENCH, sound

PROPOSALS = WORK / "propositions.json"
TITLES = {"verifier": "Vérification", "revoir": "À revoir"}
ROOM = 18_000_000  # letters in a page; above 20 MB the app's viewer refuses it

PAGE = """<!DOCTYPE html>
<html lang="fr"><meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>__TITLE__ __N__ sur __OF__</title>
<style>
:root{color-scheme:light dark;--bg:#f6f4ee;--ink:#1d2a26;--soft:#5f6f69;--card:#fff;--line:#d9d5c8;--main:#0f6b57;--other:#cfc9b8}
@media(prefers-color-scheme:dark){:root{--bg:#121816;--ink:#eef2ef;--soft:#a3b1ab;--card:#1c2421;--line:#33403b;--main:#2f9a80;--other:#46544e}}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--ink);font:17px/1.5 system-ui,sans-serif}
main{max-width:560px;margin:0 auto;padding:16px 16px 40px}
.top{display:flex;justify-content:space-between;color:var(--soft)}
.card{background:var(--card);border:1px solid var(--line);border-radius:14px;padding:16px;margin:10px 0}
h1{font-size:22px;margin:0 0 6px;text-align:center}
.fr{margin:0 0 14px;max-height:26vh;overflow:auto;text-align:center}
.bar{position:relative;height:44px;border-radius:10px;background:var(--other);overflow:hidden;cursor:pointer}
.bar i{position:absolute;top:0;bottom:0;background:var(--main)}
.bar b{position:absolute;top:0;bottom:0;width:3px;margin-left:-1px;background:var(--ink)}
.key{display:flex;justify-content:space-between;color:var(--soft);font-size:15px;margin-top:4px}
button{font:inherit;font-weight:600;min-height:48px;width:100%;border-radius:12px;border:1px solid var(--line);background:var(--card);color:var(--ink);padding:8px 12px;cursor:pointer;margin-top:10px}
button:focus-visible,summary:focus-visible{outline:3px solid var(--main);outline-offset:2px}
.main{background:var(--main);border-color:var(--main);color:#fff}
.on{outline:3px solid var(--main)}
.link{border:0;background:none;color:var(--soft);font-weight:500}
.row{display:flex;gap:10px}
p{margin:18px 0 0}
.help{color:var(--soft);font-size:15px;margin:6px 0 0}
details{margin-top:12px}summary{cursor:pointer;min-height:44px;padding:8px 0;font-weight:600}
textarea{width:100%;min-height:110px;font:14px/1.5 ui-monospace,monospace;border-radius:12px;border:1px solid var(--line);background:var(--card);color:var(--ink);padding:12px;margin-top:6px}
[hidden]{display:none}
</style>
<main>
<div class="top"><span id="place"></span><span id="count"></span></div>
<div class="card">
<h1 id="name"></h1>
<div class="fr" id="text"></div>
<div class="bar" id="bar"></div>
<div class="key"><span>gris : arabe, vert : wolof</span><span id="time"></span></div>
<button class="main" id="wolof">Écouter le wolof</button>
<button id="all">Écouter tout le verset</button>
</div>
<button class="main" id="good">C'est bon</button>
<p>Ce n'est pas bon ?</p>
<button id="other"></button>
<div class="row"><button id="sooner">Couper plus tôt</button><button id="later">Couper plus tard</button></div>
<details id="mix"><summary>L'arabe revient au milieu du wolof</summary>
<div class="help">Écoute tout le verset, et appuie au moment où la voix change.</div>
<div class="row"><button id="toArabic">L'arabe commence</button><button id="toWolof">Le wolof commence</button></div>
<button id="reset">Revenir à la proposition</button>
</details>
<button id="none">Pas de coupe possible</button>
<div class="row"><button class="link" id="back">Précédent</button><button class="link" id="skip">Passer</button></div>
<div class="help">Au clavier : espace pour écouter, entrée si c'est bon, flèches gauche et droite pour déplacer la coupe.</div>
<p>Résultat à envoyer à Claude :</p>
<textarea id="out" readonly></textarea>
<button id="copy">Copier le résultat</button>
</main>
<script>
const ID="__ID__",N="__N__",$=i=>document.getElementById(i);
const V=__DATA__;
// said[key] = passages in ms, or [] when no cut is possible
let at=0,said={},cut=[],pick=0,ctx=null,sounds={},live=[],from=0,plan=[],timer=0,turn=0;
try{said=JSON.parse(localStorage.getItem(ID))||{}}catch(e){}
const copy=p=>p.map(x=>[...x]),same=(p,q)=>JSON.stringify(p)===JSON.stringify(q);
const clock=ms=>Math.floor(ms/60000)+":"+String(Math.floor(ms/1000)%60).padStart(2,"0");
function save(){try{localStorage.setItem(ID,JSON.stringify(said))}catch(e){}}

function stop(){turn++;live.forEach(s=>{try{s.stop()}catch(e){}});live=[];plan=[];clearInterval(timer);label()}
function label(){$("wolof").textContent=plan.kind==="wolof"?"Arrêter":"Écouter le wolof";$("all").textContent=plan.kind==="all"?"Arrêter":"Écouter tout le verset"}
async function load(i){
 const v=V[i];if(sounds[v.key])return sounds[v.key];
 const raw=atob(v.sound),bytes=new Uint8Array(raw.length);
 for(let j=0;j<raw.length;j++)bytes[j]=raw.charCodeAt(j);
 return sounds[v.key]=await ctx.decodeAudioData(bytes.buffer);
}
// Plays these passages one after the other, exactly.
async function play(passages,kind){
 stop();const mine=turn;
 ctx=ctx||new (window.AudioContext||window.webkitAudioContext)();
 if(ctx.state!=="running")await ctx.resume();
 const sound=await load(at);if(mine!==turn)return;
 for(const k in sounds)if(k!==V[at].key)delete sounds[k];
 let t=ctx.currentTime+.05;plan=[];plan.kind=kind;
 for(const [a,b] of passages){
  const s=ctx.createBufferSource(),long=Math.max(.05,(b-a)/1000);
  s.buffer=sound;s.connect(ctx.destination);s.start(t,a/1000,long);
  live.push(s);plan.push([t,a,long]);t+=long+.25;
 }
 timer=setInterval(()=>{if(ctx.currentTime>t)stop();draw()},60);label();
}
function now(){ // where the ear is, in ms, or null
 if(!plan.length)return null;
 const t=ctx.currentTime;let out=null;
 for(const [start,a,long] of plan)if(t>=start)out=a+Math.min(t-start,long)*1000;
 return out;
}
const hearWolof=()=>play(cut,"wolof");

function draw(){
 const v=V[at],w=x=>(100*x/v.duration)+"%",t=now();
 $("bar").innerHTML=cut.map(([a,b])=>`<i style="left:${w(a)};width:${w(b-a)}"></i>`).join("")+(t===null?"":`<b style="left:${w(t)}"></b>`);
 $("time").textContent=(t===null?"":clock(t)+" / ")+clock(v.duration);
}
function result(){
 const good=V.filter(v=>said[v.key]&&said[v.key].length).map(v=>v.key+"="+said[v.key].map(x=>x.join("-")).join("+"));
 const none=V.filter(v=>said[v.key]&&!said[v.key].length).map(v=>v.key);
 return `__TITLE__ ${N}\\nBons : ${good.join(", ")||"aucun"}\\nSans coupe : ${none.join(", ")||"aucun"}\\nReste : ${V.length-good.length-none.length}`;
}
function show(){
 const v=V[at],n=V.filter(x=>said[x.key]).length,s=said[v.key];
 $("place").textContent=`Verset ${at+1} sur ${V.length}`;$("count").textContent=`${n} vérifié${n>1?"s":""}`;
 $("name").textContent="Sourate "+v.key.replace(":",", verset ");$("text").textContent=v.text;
 $("good").classList.toggle("on",!!s&&s.length>0&&same(s,cut));$("none").classList.toggle("on",!!s&&!s.length);
 $("other").hidden=v.proposals.length<2;$("other").textContent=`Essayer une autre coupe (${pick+1} sur ${v.proposals.length})`;
 $("out").value=result();draw();
}
function go(i,sound){
 stop();at=Math.max(0,Math.min(V.length-1,i));pick=0;
 const s=said[V[at].key];cut=copy(s&&s.length?s:V[at].proposals[0]);$("mix").open=cut.length>1;show();
 if(sound)hearWolof();
}
function answer(p){
 said[V[at].key]=p;save();
 if(at<V.length-1)go(at+1,true);else{stop();show()}
}
// The start of the first Wolof jumps to the pause before or after.
function move(way){
 const v=V[at],a=cut[0][0],p=way<0?v.pauses.filter(x=>x<a-100).pop():v.pauses.find(x=>x>a+100&&x<cut[0][1]-300);
 if(p===undefined)return;
 cut[0][0]=p;show();hearWolof();
}
// A finger is late: the pause is looked for just before it.
function near(list,t){
 const l=list.filter(x=>x>t-1600&&x<t+300);
 return l.length?l.reduce((m,x)=>Math.abs(x-t+400)<Math.abs(m-t+400)?x:m):Math.max(0,Math.round(t-400));
}
function mark(wolof){
 const v=V[at],t=now();if(t===null)return;
 const i=cut.findIndex(([a,b])=>t>=a&&t<=b);
 if(wolof){
  const s=near(v.pauses,t);
  if(i>=0)cut[i][0]=Math.max(s,i?cut[i-1][1]:0);
  else{cut=cut.filter(([a,b])=>b<=s);cut.push([s,v.duration])}
 }else if(i>=0){
  const e=near(v.ends,t);
  if(e>cut[i][0]+300){cut=cut.slice(0,i+1);cut[i][1]=e}
  else if(cut.length>1)cut=cut.slice(0,i);
 }
 show();
}
$("wolof").onclick=()=>plan.kind==="wolof"?(stop(),draw()):hearWolof();
$("all").onclick=()=>plan.kind==="all"?(stop(),draw()):play([[0,V[at].duration]],"all");
$("bar").onclick=e=>{const r=$("bar").getBoundingClientRect();play([[(e.clientX-r.left)/r.width*V[at].duration,V[at].duration]],"all")};
$("good").onclick=()=>answer(copy(cut));
$("none").onclick=()=>answer([]);
$("other").onclick=()=>{const p=V[at].proposals;pick=(pick+1)%p.length;cut=copy(p[pick]);show();hearWolof()};
$("sooner").onclick=()=>move(-1);$("later").onclick=()=>move(1);
$("toArabic").onclick=()=>mark(false);$("toWolof").onclick=()=>mark(true);
$("reset").onclick=()=>{stop();pick=0;cut=copy(V[at].proposals[0]);show()};
$("back").onclick=()=>go(at-1,true);$("skip").onclick=()=>go(at+1,true);
document.onkeydown=e=>{
 if(e.target.id==="out"||e.metaKey||e.ctrlKey||e.altKey)return;
 const f={" ":()=>$("wolof").click(),Enter:()=>$("good").click(),ArrowLeft:()=>move(-1),ArrowRight:()=>move(1)}[e.key];
 if(f){e.preventDefault();if(!e.repeat)f()}
};
$("copy").onclick=async()=>{
 $("out").select();let ok=false;
 try{await navigator.clipboard.writeText($("out").value);ok=true}catch(e){try{ok=document.execCommand("copy")}catch(e){}}
 $("copy").textContent=ok?"Copié":"Sélectionné : fais Copier";setTimeout(()=>$("copy").textContent="Copier le résultat",2500);
};
const first=V.findIndex(v=>!said[v.key]);go(first<0?0:first,false);
</script>
</html>
"""


def card(job):
    key, row, text = job
    surah, ayah = (int(n) for n in key.split(":"))
    path = AUDIO / f"{surah:03d}" / f"{surah:03d}-{ayah:03d}.mp3"
    whole = sound(path, [(0, row["duration"] / 1000)], "32k").split(",")[1]
    return {"key": key, "text": text, "sound": whole,
            **{k: row[k] for k in ("duration", "proposals", "pauses", "ends")}}


def main():
    parser = argparse.ArgumentParser(description=__doc__,
                                     formatter_class=argparse.RawTextHelpFormatter)
    parser.add_argument("--test", action="store_true")
    parser.add_argument("--file", type=Path, default=PROPOSALS)
    parser.add_argument("--name", default="verifier")
    parser.add_argument("--start", type=int, default=1, help="number of the first page")
    options = parser.parse_args()
    rows = json.loads(options.file.read_text(encoding="utf-8"))
    texts = json.loads(FRENCH.read_text(encoding="utf-8"))["versets"]
    # Easy ones first: one proposal, then several, then those with several passages.
    order = sorted(rows, key=lambda k: (any(len(p) > 1 for p in rows[k]["proposals"]),
                                        len(rows[k]["proposals"]) > 1,
                                        [int(n) for n in k.split(":")]))
    with ThreadPoolExecutor(6) as pool:
        cards = list(pool.map(card, [(k, rows[k], texts[k]) for k in order]))
    pages, size = [[]], 0
    for c in cards:
        weight = len(c["sound"]) + 2000
        if size + weight > ROOM:
            pages.append([])
            size = 0
        pages[-1].append(c)
        size += weight
    name = "essai" if options.test else options.name
    for n, page in enumerate(pages, options.start):
        cuts = json.dumps([[c["key"], c["proposals"]] for c in page])
        ident = f"{name}-{n}-{zlib.crc32(cuts.encode()):08x}"
        html = (PAGE.replace("__ID__", ident).replace("__N__", str(n))
                .replace("__OF__", str(options.start + len(pages) - 1)).replace("__TITLE__", TITLES.get(name, TITLES["verifier"]))
                .replace("__DATA__", json.dumps(page, ensure_ascii=False)))
        target = LISTEN / f"{name}-{n}.html"
        target.write_text(html, encoding="utf-8")
        wolof = sum(b - a for c in page for a, b in c["proposals"][0]) / 60000
        print(f"{target.name}: {len(page)} verses, {target.stat().st_size / 1e6:.1f} MB, "
              f"{wolof:.0f} min of Wolof, {page[0]['key']} to {page[-1]['key']}")


if __name__ == "__main__":
    main()
