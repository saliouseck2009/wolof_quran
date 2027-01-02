#!/usr/bin/env python3
"""One folder per publication, ready to publish, and the page that shows them all:

  python3 -B docs/communication/tools/dossiers.py        writes a-publier/ again

Read from memoire/publications.json, the texts of contenus/, memoire/legendes.json (what a network says differently),
A-FAIRE.md and COMPTES.md. Everything in a-publier/ is made here: never edit it by hand.
"""
import datetime as dt
import html
import json
import re
import shutil
import subprocess
import sys

sys.dont_write_bytecode = True
import comm

HOME = comm.HOME
OUT = HOME / "a-publier"
LINK = "https://saliouseck2009.github.io/wolof_quran/telecharger/?src="
FIND = "cherchez « Coran Wolof » dans le Play Store ou l'App Store"
NAMES = {"whatsapp": "WhatsApp", "facebook": "Facebook", "instagram": "Instagram", "tiktok": "TikTok", "youtube": "YouTube Shorts",
         "x": "X, ton compte", "linkedin": "LinkedIn, ton compte"}
FULL_DAYS = ["lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi", "dimanche"]
MORNINGS = [("An-Nas", 114, 6), ("Al-Falaq", 113, 5), ("Al-Ikhlas", 112, 4), ("Al-Masad", 111, 5), ("An-Nasr", 110, 3),
            ("Al-Kafirun", 109, 6), ("Al-Kawthar", 108, 3), ("Al-Ma'un", 107, 7), ("Quraysh", 106, 4), ("Al-Fil", 105, 5)]
CONFIRMED = comm.load("programme.json", {}).get("confirme")
LIMITS = {"tiktok": 2200, "instagram": 2200, "titre": 100, "x": 280, "linkedin": 3000}


def length(path):
    return float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)],
                                capture_output=True, text=True).stdout or 0)


def spoken(seconds):
    return "moins d'une minute" if seconds < 50 else "une minute environ" if seconds < 72 else "un peu plus d'une minute"


def split(text):
    """(hook, how, last words) of a caption, without its hashtags."""
    parts = [part for part in text.strip().split("\n\n") if not part.startswith("#")]
    return parts[0], "\n\n".join(parts[1:-1]), parts[-1] if len(parts) > 1 else ""


def no_question(text):
    """A WhatsApp channel has no written answers: its last question goes away."""
    return " ".join(sentence for sentence in re.split(r"(?<=[.?!])\s+", text) if not sentence.endswith("?"))


def morning(item, video):
    index = int(item["id"][-2:]) - 1
    name, number, verses = MORNINGS[index]
    after = f"Demain : {MORNINGS[index + 1][0]}." if index < 9 else "C'était la dernière. Laquelle allez-vous réécouter ?"
    lasts = spoken(length(video)) if video.exists() else "une minute environ"
    return (f"Jour {index + 1} sur 10 : {name} (sourate {number})\n\n{verses} versets, {lasts}.\n\n"
            f"Écoutez-la deux fois : une fois pour l'arabe, une fois pour le wolof.\n\nQuand c'est fait, mettez ✅.\n\n{after}")


def mornings(item, video):
    name, number, _ = MORNINGS[int(item["id"][-2:]) - 1]
    return [("whatsapp", [("Message", morning(item, video))]),
            ("tiktok", [("Légende", f"{name}, sourate {number} : l'arabe, puis le wolof.\n\nÀ qui voulez-vous la faire écouter ?\n\n"
                                    f"Application gratuite : {FIND}.\n\n#CoranWolof #Senegal #Wolof #Coran")])]


def words(item, extra):
    """What to paste, network by network: [(network, [(label, text)])]."""
    blocks = [block.strip() for block in comm.texts_of(item) or []]
    if not blocks:
        return []
    first = blocks[0]
    result = []
    for network in [name for name in NAMES if name in item["reseaux"]]:
        source = blocks[extra[network]] if network in extra else first
        hook, how, last = split(source)
        fields = []
        if network == "whatsapp":
            if network in extra or "https://" in source or source.startswith("*"):
                text = source
            else:
                text = "\n\n".join(filter(None, [f"*{hook}*", how, no_question(last), f"Android et iPhone :\n{LINK}whatsapp" if extra.get("lien_whatsapp", True) else ""]))
            fields.append(("Message", text))
            if "sondage" in extra:
                fields = fields if "whatsapp" in extra else []
                fields += [("Question du sondage", extra["sondage"][0])] + [(f"Choix {i}", choice) for i, choice in enumerate(extra["sondage"][1:], 1)]
        elif network == "facebook":
            linked = extra.get("lien_facebook", False)
            if item.get("serie") == "tutoriels" and not linked:
                source += f"\n\nApplication gratuite : {FIND}."
            fields.append(("Texte", source if "#CoranWolof" in source else source + "\n\n#CoranWolof #Senegal"))
            if linked:
                fields.append(("Premier commentaire", f"Pour l'application, sur Android et iPhone :\n{LINK}facebook"))
            if "reponse" in extra:
                fields.append(("À poster le vendredi matin, en commentaire", blocks[extra["reponse"]]))
        elif network in ("tiktok", "instagram"):
            free = f"Application gratuite : {FIND}." if network == "tiktok" else "Application gratuite, Android et iPhone : lien en bio."
            if "court" in extra:
                text = blocks[extra["court"]].replace("Application gratuite, lien en bio.", free)
            else:
                body = [item["accroche"], last, free] if network == "tiktok" else [item["accroche"], how, last, free]
                text = "\n\n".join(filter(None, body)) + "\n\n#CoranWolof #Senegal #Wolof #Coran" + (" #Islam" if network == "instagram" else "")
            fields.append(("Légende", text))
        elif network in ("x", "linkedin"):  # the developer's own accounts
            fields.append(("Texte", source))
            fields.append(("Première réponse" if network == "x" else "Premier commentaire", f"Pour l'application, sur Android et iPhone :\n{LINK}{network}"))
        else:
            fields.append(("Titre", extra.get("titre", item["accroche"].rstrip("."))))
            fields.append(("Description", f"{how or hook}\n\nCoran Wolof, application gratuite pour Android et iPhone : le lien est sur la chaîne.\n\n#CoranWolof #Wolof #Coran #Shorts"))
        result.append((network, fields))
    return result


def rank(item):
    """1 on the day of the launch, 0 the day before."""
    return (comm.day(item["date"]) - comm.day(comm.load("programme.json", {})["depart"])).days + 1


def label_day(item):
    day = rank(item)
    return f"jour-{day:02d}" if day > 0 else f"avant-{5 + day}"  # avant-1 is the first of them


def slug(text):
    return "-".join(comm.plain(text).split()[:6])


def cover(video, target, at=1.6):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", str(at), "-i", str(video), "-frames:v", "1", "-q:v", "2", str(target)], check=True)


def find_video(item):
    """The video of a publication, or where it will be, or None for a text or an image."""
    if "video" in item:
        return HOME / item["video"]
    if item.get("serie") == "dix-matins":
        return HOME / "videos/matins" / f"{MORNINGS[int(item['id'][-2:]) - 1][1]}.mp4"
    if item["id"].startswith("tutoriel-"):
        folder = next(HOME.glob(f"videos/{item['id']}-*"))
        return folder / f"{folder.name}.mp4"
    path = HOME / "videos/lancement" / f"{item['id']}.mp4"  # filmed by Saliou, edited by Claude
    return path if item["id"] in ("video-lancement", "quiz-ouverture") else None


def state_of(item, problems, ready, extra):
    if not ready:
        return "toi", extra.get("attend", "Attend la vidéo")
    if item["statut"] == "publie":
        return "fait", "Publié"
    if any(level == "bloquant" for level, _ in problems):
        return "bloque", "Bloqué : " + "; ".join(message for level, message in problems if level == "bloquant")
    waits = [message for level, message in problems if level == "attente"]
    if waits:
        return "pret", "Prêt"  # like the whole programme, it leaves once everything is online
    return "pret", "Prêt"


def inline(text):
    text = html.escape(text, quote=False)
    text = re.sub(r"`([^`]+)`", r"<code>\1</code>", text)
    text = re.sub(r"\*\*([^*]+)\*\*", r"<b>\1</b>", text)
    return re.sub(r"\[([^\]]+)\]\(([^)]+)\)", lambda m: f'<a href="{m[2] if "://" in m[2] else "index.html" if m[2].startswith("a-publier") else "../" + m[2]}">{m[1]}</a>', text)


def page_of(name):
    """The few marks used by A-FAIRE.md and COMPTES.md, with boxes to tick and texts to copy."""
    out, lines, i = [], (HOME / name).read_text(encoding="utf-8").splitlines()[1:], 0
    while i < len(lines):
        line = lines[i]
        if line.startswith("```"):
            end = lines.index("```", i + 1)
            out.append(copy_box("", "\n".join(lines[i + 1:end])))
            i = end
        elif line.startswith("## "):
            out.append(f"<h2>{inline(line[3:])}</h2>")
        elif line.startswith("- [ ] "):
            key = f"{name}:{slug(line[6:])}"
            out.append(f'<label class="todo"><input type="checkbox" data-key="{key}"><span>{inline(line[6:])}</span></label>')
        elif line.strip():
            out.append(f"<p>{inline(line)}</p>")
        i += 1
    return "\n".join(out)


def copy_box(label, text):
    head = f"<b>{html.escape(label)}</b>" if label else ""
    return f'<div class="copy">{head}<button type="button">Copier</button><pre>{html.escape(text)}</pre></div>'


DATES = ("Les dates sont fixées." if CONFIRMED else
         "Dates prévisionnelles, avec un départ supposé le " + comm.show_day(comm.day(comm.load("programme.json", {})["depart"])) + ". Elles se recalculent quand tu dis que tout est fini.")


def main():
    items = [item for item in comm.publications() if item["statut"] not in ("abandonne", "idee")]
    waiting = [item for item in comm.publications() if item["statut"] == "idee" and item.get("serie") == "tutoriels"]
    extras = comm.load("legendes.json", {})
    checks = {item["id"]: problems for item, problems in comm.check_all(comm.publications(), items)}
    OUT.mkdir(exist_ok=True)
    for old in OUT.iterdir():  # only what this tool wrote
        if old.is_dir() and re.match(r"(jour-\d\d|avant-\d|plus-tard|\d{4}-\d\d-\d\d|attend) ", old.name):
            shutil.rmtree(old)
    (OUT / "police").mkdir(exist_ok=True)
    for weight in ("Regular", "SemiBold", "Bold"):  # the page stays whole if the folder is moved
        shutil.copy(comm.REPO / "fonts" / f"Poppins-{weight}.ttf", OUT / "police")
    links, cards, count = {}, [], {}
    for item in items + waiting:
        extra, idea = extras.get(item["id"], {}), item["statut"] == "idee"
        when = comm.day(item["date"])
        video = find_video(item)
        ready = video is None or video.exists()
        texts = mornings(item, video) if item.get("serie") == "dix-matins" else words(item, extra)
        folder = OUT / (f"{'plus-tard' if idea else label_day(item)} {slug(item['sujet'])}" + (" whatsapp" if item["reseaux"] == ["whatsapp"] and item.get("groupe") else ""))
        folder.mkdir()
        files = []
        if video and ready:
            subprocess.run(["cp", "-c", str(video), str(folder / "video.mp4")], check=True)  # a clone: no room taken
            files.append("video.mp4")
            if item.get("serie") != "dix-matins":
                cover(video, folder / "couverture.jpg")
                files.append("couverture.jpg")
        if "image" in extra:
            for name, target in [(extra["image"], "image.png"), (extra["image"] + "-publication", "image.png"), (extra["image"] + "-statut", "image-whatsapp.png")]:
                path = HOME / "visuels/publications" / f"{name}.png"
                if path.exists() and ("whatsapp" in item["reseaux"] or "statut" not in name) and (item["reseaux"] != ["whatsapp"] or "publication" not in name):
                    shutil.copy(path, folder / target)
                    files.append(target)
        for network, fields in texts:
            for label, text in fields:
                limit = LIMITS["titre"] if label == "Titre" else LIMITS.get(network, 63000)
                if len(text) > limit:
                    sys.exit(f"{item['id']}, {network}, {label} : {len(text)} caractères ({limit} au plus)")
            (folder / f"{network}.txt").write_text("\n\n".join(f"{label}\n{'-' * len(label)}\n{text}" for label, text in fields) + "\n", encoding="utf-8")
            if network == "facebook" and not idea:
                month = item["date"][:7]
                links[month] = links.get(month, 0) + sum("https://" in text for _, text in fields)
        if idea:
            features = {feature["id"]: feature for feature in comm.load("fonctionnalites.json", [])}
            opens = all(features[name].get("prevue_le") or features[name]["depuis"] != "prochaine" for name in item.get("fonctions", []))
            state, why = "attend", "En réserve : ouvert avec la nouvelle version, une par semaine après le programme" if opens \
                else "Attend l'ouverture de cette fonction dans l'app"
        else:
            state, why = state_of(item, checks[item["id"]], ready, extra)
        count[state] = count.get(state, 0) + 1
        cards.append(card(item, folder.name, files, texts, state, why, idea))
    for month, number in links.items():
        if number > 8:
            sys.exit(f"{month} : {number} liens sur Facebook, 8 au plus sans abonnement. Retirer un \"lien_facebook\" de legendes.json.")
    (OUT / "index.html").write_text(PAGE.replace("@CARDS@", "\n".join(cards)).replace("@TODO@", page_of("A-FAIRE.md"))
                                    .replace("@ACCOUNTS@", page_of("COMPTES.md")).replace("@DAY@", DATES), encoding="utf-8")
    print(f"{len(cards)} dossiers : {count}. Liens Facebook par mois : {links}")


def card(item, folder, files, texts, state, why, idea):
    when = comm.day(item["date"])
    title = "Quand elle s'ouvre" if idea else f"{'Jour ' + str(rank(item)) if rank(item) > 0 else 'Avant le lancement'}, {FULL_DAYS[when.weekday()]} {comm.long_day(when)}{'' if CONFIRMED else ' (prévision)'}, {item['heure'].replace(':', ' h ')}"
    media = ""
    if "video.mp4" in files:
        poster = f' poster="{folder}/couverture.jpg"' if "couverture.jpg" in files else ""
        media = f'<video controls preload="none" src="{folder}/video.mp4"{poster}></video>'
        if not poster:
            media = media.replace('preload="none"', 'preload="metadata"')
    elif "image.png" in files or "image-whatsapp.png" in files:
        media = f'<img loading="lazy" alt="" src="{folder}/{"image.png" if "image.png" in files else "image-whatsapp.png"}">'
    networks = ""
    for network, fields in texts:
        key = f"{item['id']}:{network}"
        networks += (f'<details data-net="{network}"><summary><input type="checkbox" data-key="{key}" aria-label="Publié sur {NAMES[network]}"> {NAMES[network]}</summary>'
                     + "".join(copy_box(label, text) for label, text in fields) + "</details>")
    return (f'<article data-state="{state}" data-date="{"9999" if idea else item["date"]}"><div class="media">{media or "<span>À venir</span>"}</div><div><time>{title}</time><h3>{html.escape(item["sujet"])}</h3>'
            f'<p class="state {state}">{html.escape(why)}</p>{networks}<p class="folder">Dossier : <code>{html.escape(folder)}</code></p></div></article>')


PAGE = (comm.pathlib.Path(__file__).parent / "scene" / "a-publier.html").read_text(encoding="utf-8")

if __name__ == "__main__":
    main()
