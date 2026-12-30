"""Builds the two images of the Juz Amma challenge calendar.

Usage: python3 docs/communication/visuels/generer-calendrier.py
Needs Google Chrome. Change START to move the images, and move the planned
publications too: tools/comm.py decaler defi-juz-amma DAYS.
"""
import datetime as dt
import pathlib
import subprocess
import tempfile

START = dt.date(2027, 1, 2)
HERE = pathlib.Path(__file__).resolve().parent
FONTS = HERE.parents[2] / "fonts"
CHROME = "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"

# Surah number, name, seconds of audio (Arabic then Wolof, opening included).
SURAHS = [
    (114, "An-Nas", 71), (113, "Al-Falaq", 60), (112, "Al-Ikhlas", 39),
    (111, "Al-Masad", 68), (110, "An-Nasr", 56), (109, "Al-Kafirun", 76),
    (108, "Al-Kawthar", 43), (107, "Al-Ma'un", 82), (106, "Quraysh", 65),
    (105, "Al-Fil", 71), (104, "Al-Humaza", 96), (103, "Al-Asr", 49),
    (102, "At-Takathur", 86), (101, "Al-Qari'a", 113), (100, "Al-Adiyat", 129),
    (99, "Az-Zalzala", 102), (98, "Al-Bayyina", 220), (97, "Al-Qadr", 71),
    (96, "Al-Alaq", 179), (95, "At-Tin", 110), (94, "Ash-Sharh", 76),
    (93, "Ad-Duha", 110), (92, "Al-Layl", 199), (91, "Ash-Shams", 157),
    (90, "Al-Balad", 192), (89, "Al-Fajr", 384), (88, "Al-Ghashiya", 247),
    (87, "Al-A'la", 184), (86, "At-Tariq", 174), (85, "Al-Buruj", 304),
    (84, "Al-Inshiqaq", 274), (83, "Al-Mutaffifin", 473), (82, "Al-Infitar", 211),
    (81, "At-Takwir", 304), (80, "Abasa", 394), (79, "An-Nazi'at", 521),
    (78, "An-Naba", 504),
]
DAYS = ["lun.", "mar.", "mer.", "jeu.", "ven.", "sam.", "dim."]
MONTHS = {1: "janv.", 2: "févr."}


def cell(index, surah):
    number, name, seconds = surah
    day = START + dt.timedelta(index)
    minutes, rest = divmod(seconds, 60)
    length = f"{minutes} min {rest:02d}" if minutes else f"{rest} s"
    return (
        f'<div class="c"><div class="d"><b>{index + 1}</b>'
        f"<span>{DAYS[day.weekday()]} {day.day} {MONTHS[day.month]}</span></div>"
        f'<div class="n">{name.replace(chr(39), "’")}</div>'
        f'<div class="t">{number} · {length}</div></div>'
    )


def page(height):
    tall = height > 1500
    faces = "".join(
        f"@font-face{{font-family:P;font-weight:{w};src:url('{(FONTS / f).as_uri()}')}}"
        for w, f in [(400, "Poppins-Regular.ttf"), (500, "Poppins-Medium.ttf"),
                     (600, "Poppins-SemiBold.ttf"), (700, "Poppins-Bold.ttf")]
    )
    top, bottom = (210, 230) if tall else (44, 40)
    cells = "".join(cell(i, s) for i, s in enumerate(SURAHS))
    return f"""<!DOCTYPE html><meta charset="utf-8"><style>{faces}
*{{box-sizing:border-box;margin:0}}
body{{width:1080px;height:{height}px;background:#004A41;color:#fff;font-family:P;
padding:{top}px 44px {bottom}px;display:flex;flex-direction:column;position:relative;overflow:hidden;isolation:isolate}}
svg{{position:absolute;right:-190px;top:-230px;opacity:.16;z-index:-1}}
.k{{color:#FFE08F;font-weight:600;font-size:24px;letter-spacing:5px}}
h1{{font-size:{76 if tall else 64}px;line-height:1.1;font-weight:700;margin-top:4px}}
h1 em{{font-style:normal;color:#FFE08F}}
p{{font-size:{30 if tall else 27}px;margin:8px 0 {28 if tall else 20}px;color:#DDEBE8}}
.g{{flex:1;display:grid;grid-template-columns:repeat(5,1fr);grid-template-rows:repeat(8,1fr);gap:10px}}
.c{{background:#F6F2EA;color:#10312C;border-radius:16px;padding:0 12px;display:flex;flex-direction:column;justify-content:center;gap:{6 if tall else 1}px}}
.d{{display:flex;justify-content:space-between;align-items:baseline;font-size:19px;letter-spacing:-.2px;color:#4F5E5A}}
.d b{{color:#006E62;font-size:28px;line-height:1.1}}
.n{{font-weight:600;font-size:{26 if tall else 25}px;line-height:1.2;white-space:nowrap}}
.t{{font-size:20px;color:#6D5A17;font-weight:500;white-space:nowrap}}
.e{{grid-column:span 3;border:2px solid #FFE08F;border-radius:16px;padding:0 22px;display:flex;flex-direction:column;justify-content:center}}
.e b{{color:#FFE08F;font-size:27px;font-weight:600;line-height:1.25}}
.e span{{font-size:21px;color:#DDEBE8;line-height:1.3}}
.f{{display:flex;justify-content:space-between;align-items:center;margin-top:{26 if tall else 20}px;font-size:23px;color:#DDEBE8}}
.f b{{color:#fff;font-size:28px}}
</style><body>
<svg width="520" height="520" viewBox="0 0 520 520" fill="none" stroke="#fff" stroke-width="5">
<rect x="110" y="110" width="300" height="300"/><rect x="110" y="110" width="300" height="300" transform="rotate(45 260 260)"/><circle cx="260" cy="260" r="150"/></svg>
<div class="k">JUZ AMMA EN WOLOF</div>
<h1>37 sourates, <em>37 jours</em></h1>
<p>Une sourate par jour : l’arabe, puis la traduction en wolof.</p>
<div class="g">{cells}<div class="e"><b>Puis le Ramadan, in cha Allah</b><span>Début selon l’observation du croissant</span></div></div>
<div class="f"><b>Coran Wolof</b><span>Gratuit, sans publicité · Android et iPhone</span></div>
</body>"""


for name, height in [("calendrier-juz-amma-publication", 1350),
                     ("calendrier-juz-amma-statut", 1920)]:
    with tempfile.TemporaryDirectory() as folder:
        source = pathlib.Path(folder) / "page.html"
        source.write_text(page(height), encoding="utf-8")
        subprocess.run(
            [CHROME, "--headless=new", "--hide-scrollbars", "--force-device-scale-factor=1",
             f"--user-data-dir={folder}/profile", f"--window-size=1080,{height}",
             "--virtual-time-budget=3000", f"--screenshot={HERE / (name + '.png')}",
             source.as_uri()],
            check=True, capture_output=True, timeout=90,
        )
    print(name, "ok")
