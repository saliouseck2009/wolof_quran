"""Builds the images of the publications and of the social accounts.

Usage: python3 -B docs/communication/visuels/generer-images.py [part of a name]
Needs Google Chrome. The words are below; a verse is never written on an image.
"""
import concurrent.futures
import pathlib
import subprocess
import sys
import tempfile

HERE = pathlib.Path(__file__).resolve().parent
ROOT = HERE.parents[2]
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"
ICON = (ROOT / "assets/icon/app_icon.png").as_uri()
FACES = "".join(
    f"@font-face{{font-family:P;font-weight:{w};src:url('{(ROOT / 'fonts' / f).as_uri()}')}}"
    for w, f in [(400, "Poppins-Regular.ttf"), (500, "Poppins-Medium.ttf"), (600, "Poppins-SemiBold.ttf"), (700, "Poppins-Bold.ttf")])
POST, STATUS = (1080, 1350), (1080, 1920)


def star(size, style):
    return (f'<svg style="position:absolute;z-index:-1;opacity:.13;{style}" width="{size}" height="{size}" viewBox="0 0 520 520" fill="none" '
            'stroke="#fff" stroke-width="5"><rect x="110" y="110" width="300" height="300"/><rect x="110" y="110" width="300" height="300" '
            'transform="rotate(45 260 260)"/><circle cx="260" cy="260" r="150"/></svg>')


def shell(size, body, style=""):
    return f"""<!DOCTYPE html><meta charset="utf-8"><style>{FACES}
*{{box-sizing:border-box;margin:0}}
body{{width:{size[0]}px;height:{size[1]}px;background:radial-gradient(circle at 50% 38%,#006E62,#004A41 62%);color:#fff;font-family:P;
position:relative;overflow:hidden;isolation:isolate;display:flex;flex-direction:column}}
em{{font-style:normal;color:#FFE08F}} em.l{{display:block;white-space:nowrap}}
.logo{{border-radius:22%;display:block}}
.foot{{display:flex;align-items:center;gap:26px}} .foot b{{font-size:38px;font-weight:600;line-height:1.2}} .foot span{{font-size:27px;color:#DDEBE8}}
{style}</style><body>{body}</body>"""


FOOT = f'<div class="foot"><img class="logo" src="{ICON}" width="96" height="96"><div><b>Coran Wolof</b><br><span>Gratuit, Android et iPhone</span></div></div>'


def phrase(size, big, small="", kicker="", px=104):
    """One sentence, large: the picture of a text publication."""
    return shell(size, star(900, "right:-330px;top:-300px") + star(620, "left:-260px;bottom:-190px") +
                 f'<main>{f"<div class=k>{kicker}</div>" if kicker else ""}<h1>{big}</h1>{f"<p>{small}</p>" if small else ""}</main>{FOOT}',
                 f"body{{padding:{'250px 90px 270px' if size == STATUS else '100px 90px 90px'}}} main{{flex:1;display:flex;flex-direction:column;justify-content:center}}"
                 f"h1{{font-size:{px}px;line-height:1.14;font-weight:700;text-wrap:balance}} p{{font-size:40px;line-height:1.4;color:#DDEBE8;margin-top:44px;text-wrap:balance}}"
                 ".k{color:#FFE08F;font-weight:600;font-size:34px;margin-bottom:30px}")


def listing(size, title, rows):
    lines = "".join(f'<div class="r"><b>{i}</b><div><strong>{name}</strong><span>{text}</span></div></div>' for i, (name, text) in enumerate(rows, 1))
    return shell(size, star(900, "right:-330px;top:-300px") + f"<h1>{title}</h1><main>{lines}</main>{FOOT}",
                 f"body{{padding:{'250px 80px 270px' if size == STATUS else '90px 80px 80px'}}} h1{{font-size:84px;line-height:1.12;font-weight:700}}"
                 "main{flex:1;display:flex;flex-direction:column;justify-content:center;gap:26px;padding:36px 0}"
                 ".r{background:#F6F2EA;color:#10312C;border-radius:28px;padding:26px 34px;display:flex;gap:30px;align-items:center}"
                 ".r b{flex:none;width:72px;height:72px;border-radius:50%;background:#006E62;color:#fff;font-size:36px;display:flex;align-items:center;justify-content:center}"
                 ".r strong{display:block;font-size:42px;font-weight:600;line-height:1.2} .r span{font-size:29px;line-height:1.35;color:#4F5E5A}")


def question(text, answers):
    lines = "".join(f'<div class="r"><b>{letter}</b>{answer}</div>' for letter, answer in zip("ABC", answers))
    return shell(POST, star(900, "right:-330px;top:-300px") + f'<div class="k">La question du jeudi soir</div><main><h1>{text}</h1><section>{lines}</section></main>{FOOT}',
                 "body{padding:86px 80px 80px} .k{color:#FFE08F;font-weight:600;font-size:36px} main{flex:1;display:flex;flex-direction:column;justify-content:center;gap:54px}"
                 "h1{font-size:64px;line-height:1.2;font-weight:700;text-wrap:balance} section{display:grid;gap:22px}"
                 ".r{background:#F6F2EA;color:#10312C;border-radius:26px;padding:24px 32px;display:flex;gap:28px;align-items:center;font-size:40px;font-weight:500;line-height:1.25}"
                 ".r b{flex:none;width:68px;height:68px;border-radius:50%;background:#006E62;color:#fff;font-size:34px;display:flex;align-items:center;justify-content:center}")


SURAHS = ["An-Nas", "Al-Falaq", "Al-Ikhlas", "Al-Masad", "An-Nasr", "Al-Kafirun", "Al-Kawthar", "Al-Ma’un", "Quraysh", "Al-Fil"]


def mornings(size):
    cells = "".join(f'<div class="c"><i>Matin {i + 1}</i><strong>{name}</strong><span>Sourate {114 - i}</span></div>' for i, name in enumerate(SURAHS))
    return shell(size, star(900, "right:-330px;top:-300px") + f'<h1>Dix sourates <em class=l>pour ce Ramadan</em></h1><p>Chaque matin, une sourate : l’arabe, puis le wolof.</p><main>{cells}</main>{FOOT}',
                 f"body{{padding:{'240px 70px 270px' if size == STATUS else '76px 70px 70px'}}} h1{{font-size:80px;line-height:1.12;font-weight:700}} p{{font-size:34px;color:#DDEBE8;margin-top:16px}}"
                 "main{flex:1;display:grid;grid-template-columns:1fr 1fr;gap:18px;padding:36px 0}"
                 ".c{background:#F6F2EA;color:#10312C;border-radius:24px;padding:12px 28px;display:flex;flex-direction:column;justify-content:center}"
                 ".c i{font-style:normal;font-size:26px;color:#006E62;font-weight:600} .c strong{font-size:42px;font-weight:600;line-height:1.2} .c span{font-size:25px;color:#6D5A17;font-weight:500}")


def banner(size, safe, px):
    """A cover: everything stays in the middle area that phones and computers both show."""
    return shell(size, star(size[1] * 1.5, f"right:-{size[1] * .45}px;top:-{size[1] * .4}px") + star(size[1] * 1.1, f"left:-{size[1] * .4}px;bottom:-{size[1] * .45}px") +
                 f'<div class="s"><img class="logo" src="{ICON}" width="{px * 2.5}" height="{px * 2.5}"><div><h1>Écoutez le Coran, <em>comprenez en wolof</em></h1><p>Les 114 sourates. Gratuit, Android et iPhone</p></div></div>',
                 f"body{{align-items:center;justify-content:center;background:radial-gradient(circle at 50% 50%,#006E62,#004A41 70%)}} .s{{width:{safe[0]}px;height:{safe[1]}px;display:flex;align-items:center;justify-content:center;gap:{px * .8}px}}"
                 f"h1{{font-size:{px}px;line-height:1.16;font-weight:700;white-space:nowrap}} h1 em{{display:block}} p{{font-size:{px * .46}px;color:#DDEBE8;margin-top:{px * .2}px;white-space:nowrap}}")


def profile():
    return f'<!DOCTYPE html><style>*{{margin:0}}body{{width:1080px;height:1080px;overflow:hidden;background:#006E62;display:grid;place-items:center}}img{{width:820px;height:820px}}</style><img src="{ICON}">'


WAYS = [("Partager", "Envoyer l’application à une personne"), ("Signaler", "Un audio ou un texte qui ne va pas"),
        ("Noter", "Laisser un avis sur le store"), ("Essayer", "Voir les nouveautés avant leur sortie")]
IMAGES = {
    "publications/an-nas-publication": (POST, lambda: phrase(POST, "Vous la récitez. <em class=l>Que dit-elle ?</em>", px=118)),
    "publications/al-fatiha-publication": (POST, lambda: phrase(POST, "Qui vous a appris <em class=l>Al-Fatiha ?</em>", px=118)),
    "publications/un-verset-publication": (POST, lambda: phrase(POST, "<em>Un</em> verset <br>par jour.", "Choisissez une courte sourate, et quelqu’un avec qui l’écouter.", px=132)),
    "publications/un-verset-statut": (STATUS, lambda: phrase(STATUS, "<em>Un</em> verset <br>par jour.", "Choisissez une courte sourate, et quelqu’un avec qui l’écouter.", px=132)),
    "publications/dix-sourates-publication": (POST, lambda: mornings(POST)),
    "publications/dix-sourates-statut": (STATUS, lambda: mornings(STATUS)),
    "publications/quatre-facons-publication": (POST, lambda: listing(POST, "Quatre façons <em class=l>de participer</em>", WAYS)),
    "publications/quatre-facons-statut": (STATUS, lambda: listing(STATUS, "Quatre façons <em class=l>de participer</em>", WAYS)),
    "publications/question-1": (POST, lambda: question("Combien d’étoiles Youssouf, paix sur lui, voit-il <em>dans son rêve ?</em>", ["Sept", "Onze", "Douze"])),
    "publications/question-2": (POST, lambda: question("Où Yunus, paix sur lui, s’enfuit-il <em>avant d’être avalé par le poisson ?</em>", ["Dans le désert", "Dans une grotte de la montagne", "Vers un bateau chargé"])),
    "publications/question-3": (POST, lambda: question("L’armée de Sulayman, paix sur lui, arrive. <em>Que dit une fourmi aux autres ?</em>", ["D’apporter leurs provisions au roi", "De rentrer dans leurs demeures", "D’attaquer l’armée"])),
    "publications/question-4": (POST, lambda: question("Qui recueille le bébé Musa, paix sur lui, <em>porté par le fleuve ?</em>", ["Les gens de Pharaon", "Une caravane de passage", "Des pêcheurs"])),
    "publications/korite-publication": (POST, lambda: phrase(POST, "Dewenati !", "Merci d’avoir lu, écouté et partagé avec nous pendant ce mois.", px=150)),
    "publications/korite-statut": (STATUS, lambda: phrase(STATUS, "Dewenati !", "Merci d’avoir lu, écouté et partagé avec nous pendant ce mois.", px=150)),
    "comptes/profil": ((1080, 1080), profile),
    "comptes/couverture-facebook": ((1640, 624), lambda: banner((1640, 624), (1100, 460), 58)),
    "comptes/banniere-youtube": ((2560, 1440), lambda: banner((2560, 1440), (1440, 400), 78)),
    "comptes/banniere-x": ((1500, 500), lambda: banner((1500, 500), (1000, 300), 50)),
}


def draw(name):
    (width, height), page = IMAGES[name]
    with tempfile.TemporaryDirectory() as folder:
        source = pathlib.Path(folder) / "page.html"
        source.write_text(page(), encoding="utf-8")
        subprocess.run([CHROME, "--headless=new", "--hide-scrollbars", "--force-device-scale-factor=1", f"--user-data-dir={folder}/profile",
                        f"--window-size={width},{height}", "--virtual-time-budget=2000", f"--screenshot={HERE / (name + '.png')}", source.as_uri()],
                       check=True, capture_output=True, timeout=60)
    return name


if __name__ == "__main__":
    wanted = [name for name in IMAGES if len(sys.argv) < 2 or sys.argv[1] in name]
    with concurrent.futures.ThreadPoolExecutor(4) as pool:
        for done in pool.map(draw, wanted):
            print(done)
