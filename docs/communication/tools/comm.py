#!/usr/bin/env python3
"""Editorial memory, calendar and project knowledge of Coran Wolof.

Standard library only. The texts shown are in French, for the owner of the app.

  comm.py bilan                  start of a session: project state, calendar, what is late
  comm.py etat                   check the stores and the remote config, rewrite FICHE-PROJET.md
  comm.py ajouter -              add publications from a JSON list on stdin
  comm.py verifier [id ...]      check planned publications (repetitions, charter, features)
  comm.py statut ID STATUT       propose, valide, publie, abandonne (--raison, --date, --lien)
  comm.py modifier ID champ=valeur ...   correct a publication (a validated one goes back to "propose")
  comm.py programme [DATE]        what day the programme starts, and every date after it (--confirme: for real)
  comm.py decaler SERIE JOURS    move the unpublished publications of a series, and say what it breaks
  comm.py regler ID [REPONSE]    close an open point of memoire/a-regler.json
  comm.py resultats ID cle=valeur ...   results, and --lecon "what we learned"
  comm.py chercher MOTS          look for a subject already treated
  comm.py verset 14:4 [...]      French text of a verse, the one the app shows
"""
import argparse
import concurrent.futures
import datetime as dt
import difflib
import html
import json
import os
import pathlib
import re
import subprocess
import sys
import unicodedata
import urllib.parse
import urllib.request

HOME = pathlib.Path(os.environ.get("COMM_HOME", pathlib.Path(__file__).resolve().parents[1]))
REPO = pathlib.Path(__file__).resolve().parents[3]
MEMORY = HOME / "memoire"
PLAY = "https://play.google.com/store/apps/details?id=com.saliouseck.wolofquran&hl=fr"
APPLE = "https://itunes.apple.com/lookup?id=6761394820&country=sn"
CONFIG = ("https://gist.githubusercontent.com/saliouseck2009/"
          "e0ef3cffe91ba33e27f0b5c1825a11f0/raw/support_config.json")
AUDIO = "https://github.com/saliouseck2009/algo-practice/raw/refs/heads/main/availability.json"
STATUSES = ["idee", "propose", "valide", "publie", "abandonne"]
LABELS = {"idee": "Idée", "propose": "À valider", "valide": "Validé",
          "publie": "Publié", "abandonne": "Abandonné"}
NETWORKS = ["whatsapp", "facebook", "tiktok", "instagram", "x", "youtube", "linkedin"]
MONTHS = ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août",
          "septembre", "octobre", "novembre", "décembre"]
DAYS = ["lun.", "mar.", "mer.", "jeu.", "ven.", "sam.", "dim."]
REQUIRED = ["date", "reseaux", "pilier", "sujet", "angle", "accroche", "demande", "format"]


def today():
    return dt.date.fromisoformat(os.environ.get("COMM_TODAY", dt.date.today().isoformat()))


def load(name, default):
    path = MEMORY / name
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else default


def save(name, data):
    # Written aside, then renamed: an interrupted run never truncates the memory.
    path = MEMORY / name
    temporary = path.with_suffix(".tmp")
    temporary.write_text(json.dumps(data, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    temporary.replace(path)


def publications():
    return load("publications.json", [])


def day(value):
    return dt.date.fromisoformat(value)


def long_day(value):
    return f"{'1er' if value.day == 1 else value.day} {MONTHS[value.month - 1]}"


def show_day(value):
    return f"{DAYS[value.weekday()]} {value.day:02d}/{value.month:02d}/{value.year}"


# ── Project knowledge ────────────────────────────────────────────────


def fetch(url):
    request = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
    with urllib.request.urlopen(request, timeout=12) as answer:
        return answer.read().decode("utf-8")


def read_play():
    page = fetch(PLAY)
    text = re.sub(r"<script.*?</script>|<style.*?</style>", "", page, flags=re.S)
    text = re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", text)))
    version = re.search(r'\["(\d+\.\d+\.\d+)"\]', page)
    rating = re.search(r"(\d,\d) star ([\d\s]+) avis", text)
    installs = re.search(r"([\d,. ]+[kM]?\+) Téléchargements", text)
    return {
        "android_version": version and version.group(1),
        "android_note": rating and rating.group(1),
        "android_avis": rating and int(re.sub(r"\D", "", rating.group(2))),
        "android_telechargements": installs and installs.group(1).strip(),
    }


def read_apple():
    app = json.loads(fetch(APPLE))["results"][0]
    return {"ios_version": app["version"], "ios_date": app["currentVersionReleaseDate"][:10],
            "ios_note": app.get("averageUserRating"), "ios_avis": app.get("userRatingCount")}


def read_config():
    config = json.loads(fetch(CONFIG))
    return {"quiz_enabled": config.get("quiz_enabled") is True,
            "seasonal_theme": config.get("seasonal_theme")}


def read_audio():
    readers = json.loads(fetch(AUDIO))["reciters"]
    return {"sourates_audio": len(set(readers[0]["availableSurahs"])),
            "recitateurs": [reader["id"] for reader in readers]}


def read_code():
    def git(*arguments):
        return subprocess.run(["git", "-C", str(REPO), *arguments], check=True,
                              capture_output=True, text=True, timeout=20).stdout.strip()
    pubspec = git("show", "origin/main:pubspec.yaml")
    return {"main_commit": git("rev-parse", "origin/main"),
            "main_version": re.search(r"^version: *([\d.]+)", pubspec, re.M).group(1),
            "notes_de_version": git("ls-tree", "--name-only", "origin/main", "release_notes/").split()}


SOURCES = {"Google Play": read_play, "App Store": read_apple,
           "réglages à distance": read_config, "audios": read_audio, "code": read_code}


def number(version):
    return tuple(int(part) for part in version.split("."))


def feature_state(feature, state):
    """(is live, words for the reader), from the facts of the stores."""
    since = feature["depuis"]
    if since == "prochaine":
        return False, "Pas en ligne : prochaine version"
    here = [name for name, key in [("Android", "android_version"), ("iPhone", "ios_version")]
            if state.get(key) and number(state[key]) >= number(since)]
    if not here:
        return False, f"Pas en ligne : attend la {since}"
    switch = feature.get("interrupteur")
    if switch == "quiz_enabled" and not state.get("quiz_enabled"):
        return False, "Dans l'app, mais pas encore ouvert à distance"
    if switch == "seasonal_theme":
        theme = state.get("seasonal_theme") or {}
        start = theme.get("start") and day(theme["start"]) - dt.timedelta(1)
        end = theme.get("eid_end") and day(theme["eid_end"])
        if not theme.get("enabled"):
            return False, "Dans l'app, éteint à distance"
        if start and today() < start:
            return False, f"Visible à partir du {show_day(start)}"
        if end and today() > end:
            return False, "Terminé pour cette année"
    return True, "En ligne" if len(here) == 2 else f"En ligne sur {here[0]} seulement"


def refresh():
    """Asks every source at once; a source that fails keeps its last known facts."""
    old = load("etat.json", {})
    new, failed = dict(old), []
    with concurrent.futures.ThreadPoolExecutor() as pool:
        jobs = {name: pool.submit(read) for name, read in SOURCES.items()}
        for name, job in jobs.items():
            try:
                new.update({key: value for key, value in job.result().items() if value is not None})
            except Exception as error:  # Offline or a changed page: say it, go on.
                failed.append(f"{name} ({type(error).__name__})")
    changes = [f"{key} : {old[key]} → {new[key]}" for key in new
               if key in old and old[key] != new[key] and key not in ("verifie_le", "main_commit")]
    if old.get("main_commit") and old["main_commit"] != new.get("main_commit"):
        log = subprocess.run(["git", "-C", str(REPO), "log", "--no-merges", "--format=%s",
                              f"{old['main_commit']}..{new['main_commit']}"],
                             capture_output=True, text=True).stdout.strip().splitlines()
        changes += [f"nouveau sur main : {line}" for line in log[:12]]
    if len(failed) < len(SOURCES):
        new["verifie_le"] = today().isoformat()
    save("etat.json", new)
    figures = {key: new.get(key) for key in
               ("android_note", "android_avis", "android_telechargements", "ios_note", "ios_avis")}
    history = load("mesures.json", [])
    if not {"Google Play", "App Store"} & {name.split(" (")[0] for name in failed}:
        if not history or day(history[-1]["date"]) <= today() - dt.timedelta(6):
            save("mesures.json", history + [{"date": today().isoformat(), **figures}])
    write_project(new)
    return new, changes, failed


def write_project(state):
    live, waiting = [], []
    for feature in load("fonctionnalites.json", []):
        ok, words = feature_state(feature, state)
        (live if ok else waiting).append(f"| {feature['nom']} | {words} | {feature.get('dire', '')} |")
    accounts = ", ".join(f"[{account['reseau']}]({account['lien']})" for account in load("comptes.json", []))
    head = "| Fonction | État | À savoir |\n| --- | --- | --- |\n"
    (HOME / "FICHE-PROJET.md").write_text(f"""# Fiche projet

Écrite par `tools/comm.py etat` le {show_day(day(state["verifie_le"]))}. Ne pas modifier à la main : corriger `memoire/fonctionnalites.json`.

| | Google Play | App Store Sénégal |
| --- | --- | --- |
| Version en ligne | {state.get("android_version", "?")} | {state.get("ios_version", "?")} |
| Note | {state.get("android_note", "?")} ({state.get("android_avis", "?")} avis) | {state.get("ios_note", "?")} ({state.get("ios_avis", "?")} notes) |
| Téléchargements | {state.get("android_telechargements", "?")} | non public |

Audio en wolof : {state.get("sourates_audio", "?")} sourates sur 114, imam Assane Sarr. Gratuit, sans publicité, sans compte. Interface en français, anglais et arabe.

Lien à partager : `https://saliouseck2009.github.io/wolof_quran/telecharger/?src=` suivi de whatsapp, facebook, tiktok, instagram, x, youtube ou linkedin.

Nos comptes : {accounts}. Sur X et LinkedIn, Saliou publie avec ses comptes personnels.

## En ligne : on peut en parler

{head}{chr(10).join(live)}

## Pas en ligne : on n'en parle pas

{head}{chr(10).join(waiting)}
""", encoding="utf-8")


# ── Verses ──


STRING = r'''(?:"(?:[^"\\]|\\.)*"|'(?:[^'\\]|\\.)*')'''


def translation():
    """{(surah, verse): text} from the package the app itself uses, or {} without `pub get`."""
    config = REPO / ".dart_tool" / "package_config.json"
    if not config.exists():
        return {}
    roots = {package["name"]: package["rootUri"] for package in json.loads(config.read_text())["packages"]}
    if "quran" not in roots:
        return {}
    root = pathlib.Path(urllib.parse.unquote(urllib.parse.urlparse(roots["quran"]).path))
    path = root / "lib" / "translations" / "fr_hamidullah.dart"
    if not path.exists():
        return {}
    found = re.findall(rf'"surah_number":\s*(\d+),\s*"verse_number":\s*(\d+),\s*"content":\s*((?:{STRING}\s*)+)',
                       path.read_text(encoding="utf-8"))
    return {(int(surah), int(verse)): "".join(
        re.sub(r"\\(.)", lambda mark: "\n" if mark.group(1) == "n" else mark.group(1), part[1:-1])
        for part in re.findall(STRING, content)) for surah, verse, content in found}


def misquoted(text, verses):
    """References whose quotation « ... » is not the text of the app, word for word."""
    wrong = []
    for quote, surah, verse in re.findall(r"«([^»]+)»\s*\([^)]*?(\d+):(\d+)", text):
        source = plain(verses.get((int(surah), int(verse)), ""))
        pieces = [plain(piece) for piece in re.split(r"\[?(?:\.{3}|…)\]?", quote)]
        if not all(piece in source for piece in pieces):
            wrong.append(f"{surah}:{verse}")
    return wrong


# ── Checks ───────────────────────────────────────────────────────────


def plain(text):
    text = unicodedata.normalize("NFKD", text.lower())
    text = "".join(letter for letter in text if not unicodedata.combining(letter))
    return re.sub(r"[^a-z0-9]+", " ", text).strip()


SMALL = set("a au aux avec ce ces cette dans de des du elle en est et il je la le les leur lui ma "
            "mais me mes moi mon ne nos notre nous on ou par pas pour qu que qui sa se ses son sur "
            "ta te tes toi ton tu un une vos votre vous y d l s c j n m t".split())


def alike(first, second):
    """0 to 1: the closer of the wording and of the shared words."""
    first, second = plain(first), plain(second)
    words = [set(text.split()) - SMALL for text in (first, second)]
    shared = len(words[0] & words[1]) / max(1, min(len(words[0]), len(words[1])))
    if min(len(words[0]), len(words[1])) < 3:
        shared = 0
    return max(shared, difflib.SequenceMatcher(None, first, second).ratio())


def texts_of(item):
    """The ready-to-publish blocks of the linked section ("file.md#3")."""
    target = item.get("texte")
    if not target:
        return []
    name, _, section = target.partition("#")
    path = HOME / name
    if not path.exists():
        return None
    content = path.read_text(encoding="utf-8")
    if section:
        found = re.search(rf"^## {re.escape(section)}\..*?(?=^## |\Z)", content, re.M | re.S)
        if not found:
            return None
        content = found.group(0)
    return re.findall(r"```text\n(.*?)```", content, re.S)


def check(item, items, rules, features, state):
    problems = []

    def add(level, message):
        problems.append((level, message))

    for key in REQUIRED:
        if not item.get(key):
            add("bloquant", f"champ manquant : {key}")
    if problems:
        return problems
    if item["pilier"] not in rules["piliers"]:
        add("bloquant", f"pilier inconnu : {item['pilier']}")
    if item["angle"] not in rules["angles"]:
        add("bloquant", f"angle inconnu : {item['angle']}")
    for network in set(item["reseaux"]) - set(NETWORKS):
        add("bloquant", f"réseau inconnu : {network}")

    for name in item.get("fonctions", []):
        feature = features.get(name)
        if not feature:
            add("bloquant", f"fonction absente de la fiche projet : {name}")
            continue
        ok, words = feature_state(feature, state)
        if not ok and not (words.startswith("Visible à partir") and theme_open(item, state)):
            if expected(item, feature):
                add("attente", f"« {feature['nom']} » : prévue le {show_day(day(feature['prevue_le']))}, pas encore en ligne")
            else:
                add("bloquant", f"« {feature['nom']} » : {words}")

    blocks = texts_of(item)
    if blocks is None:
        add("attention", f"texte introuvable : {item['texte']}")
    blocks = blocks or []
    everything = "\n".join([item["accroche"], item["sujet"], *blocks])
    source = item.get("hadith") or {}
    sourced = all(source.get(key) for key in ("recueil", "numero", "degre", "relu_par"))
    for rule in rules["mots"]:
        found = re.search(rule["motif"], everything, re.I)
        if found and not (sourced and "hadith" in rule["motif"]):
            add(rule["niveau"], f"« {found.group(0)} » : {rule['raison']}")
    for feature in features.values():
        for word in feature.get("mots", []):
            if (word.lower() in everything.lower() and not feature_state(feature, state)[0]
                    and feature["id"] not in item.get("fonctions", [])):
                add("attente" if expected(item, feature) else "bloquant", f"« {word} » : cette fonction n'est pas en ligne")
    if re.search(r"allah dit|dans le coran\s*:", everything, re.I) and not re.search(r"\d+:\d+", everything):
        add("bloquant", "verset cité sans référence")
    if re.search(r"»\s*\([^)]*\d+:\d+", everything):
        verses = translation()
        if not verses:
            add("attention", "verset non comparé : lancer « fvm flutter pub get »")
        for reference in misquoted(everything, verses) if verses else []:
            add("bloquant", f"{reference} : le texte cité n'est pas celui de l'app (comm.py verset {reference})")
    if item["reseaux"] == ["x"]:
        for block in blocks:
            length = len(re.sub(r"https?://\S+", "x" * 23, block.strip()))
            if length > rules["x_caracteres"]:
                add("bloquant", f"{length} caractères sur X ({rules['x_caracteres']} au plus)")

    others = [other for other in items if other["id"] != item.get("id")]
    when = day(item["date"])
    gaps = rules["ecarts_jours"]
    same_series = lambda other: item.get("serie") and item.get("serie") == other.get("serie")
    for other in others:
        if other["statut"] == "abandonne":
            if other.get("refuse") and max(alike(item["sujet"], other["sujet"]),
                                           alike(item["accroche"], other["accroche"])) >= 0.6:
                add("bloquant", f"proche d'une idée refusée par Saliou ({other['id']}) : "
                                f"{other.get('raison') or 'sans raison notée'}")
            continue
        apart = abs((when - day(other["date"])).days)
        if same_series(other) or (item.get("groupe") and item["groupe"] == other.get("groupe")):
            continue
        if other["statut"] == "idee":
            if item["statut"] != "idee" and not item.get("serie") and apart <= gaps["sujet"] and max(
                    alike(item["sujet"], other["sujet"]), alike(item["accroche"], other["accroche"])) >= 0.6:
                add("attention", f"proche d'une idée en réserve : {other['id']} « {other['sujet']} »")
            continue
        if apart <= gaps["accroche"] and alike(item["accroche"], other["accroche"]) >= 0.72:
            add("bloquant", f"accroche déjà utilisée à {apart} j : {other['id']} « {other['accroche']} »")
        elif apart <= gaps["sujet"] and alike(item["sujet"], other["sujet"]) >= 0.66:
            add("attention", f"sujet proche à {apart} j : {other['id']} « {other['sujet']} »")
        shared = set(item.get("reperes", [])) & set(other.get("reperes", []))
        if shared and apart <= gaps["repere"] and not other.get("serie") and not item.get("serie"):
            names = ", ".join(("verset " if ":" in one else "sourate ") + one for one in sorted(shared))
            add("attention", f"{names} déjà au centre de {other['id']} ({apart} j)")
    if not item.get("serie"):
        for name in set(item.get("fonctions", [])) - set(rules["fonctions_de_base"]):
            near = [other for other in others if not other.get("serie")
                    and other["statut"] not in ("abandonne", "idee")
                    and name in other.get("fonctions", [])
                    and 0 <= (when - day(other["date"])).days <= gaps["fonction"]]
            if len(near) >= 3:
                add("attention", f"fonction « {name} » déjà montrée {len(near)} fois en {gaps['fonction']} j")
        for network in item["reseaux"]:
            before = sorted((other for other in others if network in other["reseaux"]
                             and not other.get("serie") and other["statut"] not in ("abandonne", "idee")
                             and day(other["date"]) <= when), key=lambda other: other["date"])
            if before and before[-1]["angle"] == item["angle"]:
                add("attention", f"même angle ({item['angle']}) que la précédente sur {network} : {before[-1]['id']}")
            last = before[-rules["meme_demande_de_suite"] + 1:]
            if len(last) == rules["meme_demande_de_suite"] - 1 and all(
                    alike(other["demande"], item["demande"]) >= 0.8 for other in last):
                add("attention", f"même demande {rules['meme_demande_de_suite']} fois de suite sur {network}")
            crowd = [other for other in others if other["date"] == item["date"]
                     and not other.get("serie") and network in other["reseaux"]
                     and other["statut"] not in ("abandonne", "idee")]
            if len(crowd) >= rules["publications_par_jour_et_reseau"]:
                add("attention", f"déjà {len(crowd)} publication ce jour-là sur {network} : {crowd[0]['id']}")
    return problems


def expected(item, feature):
    """Whether the publication may be prepared now: the feature should be out by then, and there is time to see.
    Three days before, a feature still missing blocks again, so that nothing is announced too early."""
    return bool(feature.get("prevue_le")) and feature["prevue_le"] <= item["date"] \
        and day(item["date"]) > today() + dt.timedelta(3)


def in_event(when, first, last):
    """Whether a day falls between two events, both read from evenements.json."""
    dates = {event["nom"]: event["date"] for event in load("evenements.json", [])}
    return first in dates and last in dates and dates[first] <= when.isoformat() < dates[last]


def start_programme(items, start, confirmed):
    """Every date of the programme from its first day. A few follow an event (the eve of Ramadan) instead."""
    events = {event["nom"]: day(event["date"]) for event in load("evenements.json", [])}
    moved = [item for item in items if "jour" in item and item["statut"] in ("propose", "valide")]
    for item in moved:
        name, gap = item.get("evenement", (None, 0))
        when = events[name] + dt.timedelta(gap) if name else start + dt.timedelta(item["jour"] - 1)
        item["date"] = when.isoformat()
        if item.get("heure") in ("17:30", "20:30"):  # during Ramadan, before the fast is broken
            item["heure"] = "17:30" if in_event(when, "Ramadan 1448", "Korité") else "20:30"
    features = load("fonctionnalites.json", [])
    for feature in features:
        if feature.get("prevue_le"):
            feature["prevue_le"] = start.isoformat()
    save("fonctionnalites.json", features)
    save("programme.json", {"depart": start.isoformat(), "confirme": confirmed})
    return moved


def theme_open(item, state):
    """Whether the Ramadan look shows on the day of the publication."""
    theme = state.get("seasonal_theme") or {}
    if not theme.get("enabled") or not theme.get("start"):
        return False
    start = day(theme["start"]) - dt.timedelta(1)
    return start <= day(item["date"]) <= day(theme.get("eid_end") or "2999-01-01")


def check_all(items, chosen):
    rules = load("regles.json", {})
    features = {feature["id"]: feature for feature in load("fonctionnalites.json", [])}
    state = load("etat.json", {})
    return [(item, check(item, items, rules, features, state)) for item in chosen]


def open_points(item=None):
    """What still waits for an answer, for one publication or for all of them."""
    return [point for point in load("a-regler.json", []) if not point.get("regle_le") and (
        item is None or set(point.get("fonctions", [])) & set(item.get("fonctions", [])))]


def provisional():
    """The open point that keeps the whole plan provisional, if any: `regler plan` closes it."""
    return next((point for point in open_points() if point["id"] == "plan" and point.get("provisoire")), None)


def print_checks(results):
    clean = 0
    for item, problems in results:
        if not problems:
            clean += 1
            continue
        print(f"{item.get('id', '(nouveau)')}")
        for level, message in problems:
            idea = item.get("statut") == "idee"
            print(f"  {'à savoir ' if idea else {'bloquant': 'BLOQUANT ', 'attente': 'attend   '}.get(level, 'attention')}  {message}")
    print(f"{len(results)} contrôlée(s), {clean} sans remarque.")
    return any(level == "bloquant" for _, problems in results for level, _ in problems)


# ── Calendar ─────────────────────────────────────────────────────────


def balance(items, days=28):
    """Share of each pillar around today, a series counting as one per week."""
    rules = load("regles.json", {})
    start, end = today() - dt.timedelta(days), today() + dt.timedelta(days)
    seen, counts = set(), {name: 0 for name in rules["piliers"]}
    for item in items:
        when = day(item["date"])
        if item["statut"] in ("abandonne", "idee") or not start <= when <= end:
            continue
        if when < today() and item["statut"] != "publie":
            continue  # Planned, never published: nobody saw it.
        key = (item["serie"], when.isocalendar()[:2]) if item.get("serie") else item.get("groupe") or item["id"]
        if key not in seen and item["pilier"] in counts:
            seen.add(key)
            counts[item["pilier"]] += 1
    total = sum(counts.values())
    return [(rule["nom"], counts[name], round(100 * counts[name] / total) if total else 0, rule["part"])
            for name, rule in rules["piliers"].items()], total


def row(item):
    name, _, section = item.get("texte", "").partition("#")
    text = f" · [texte{' ' + section if section else ''}]({name})" if name else ""
    return (f"| {show_day(day(item['date']))} {item.get('heure', '')} | {', '.join(item['reseaux'])} "
            f"| {item['sujet']}{text} | {LABELS[item['statut']]} | `{item['id']}` |")


def write_calendar(items):
    now = today()
    active = sorted((item for item in items if item["statut"] not in ("abandonne", "idee")),
                    key=lambda item: (item["date"], item.get("heure", "")))
    late = [item for item in active if day(item["date"]) < now and item["statut"] != "publie"]
    soon = [item for item in active if now <= day(item["date"]) <= now + dt.timedelta(20)]
    later = [item for item in active if day(item["date"]) > now + dt.timedelta(20)]
    done = [item for item in active if item["statut"] == "publie"][-15:]
    ideas = [item for item in items if item["statut"] == "idee"]
    head = "| Quand | Réseaux | Sujet | Statut | Identifiant |\n| --- | --- | --- | --- | --- |\n"

    def table(rows):
        return head + "\n".join(map(row, rows)) if rows else "Rien."

    weeks = {}
    for item in later:
        monday = day(item["date"]) - dt.timedelta(day(item["date"]).weekday())
        weeks.setdefault(monday, []).append(item)
    ahead = "\n".join(
        f"| {show_day(monday)} | {len(group)} | "
        f"{'; '.join(dict.fromkeys(item.get('serie') or item['sujet'] for item in group))} |"
        for monday, group in sorted(weeks.items()))
    events = "\n".join(
        f"| {event['nom']} | {show_day(day(event['date']))} | {event['certitude']} "
        f"| {show_day(day(event['date']) - dt.timedelta(event['preparer_jours']))} |"
        for event in load("evenements.json", []) if day(event["date"]) >= now)
    draft = provisional()
    shares, total = balance(items)
    mix = "\n".join(f"| {name} | {count} | {share} % | {aim} % |" for name, count, share, aim in shares)
    (HOME / "CALENDRIER.md").write_text(f"""# Calendrier de publication

Écrit par `tools/comm.py` le {show_day(now)}. Ne pas modifier à la main : la source est `memoire/publications.json`.

{'**PLAN PROVISOIRE.** ' + draft['quoi'] + chr(10) + chr(10) if draft else ''}{('## Dates passées, à replacer' if draft else '## En retard') + chr(10) + chr(10) + table(late) + chr(10) if late else ''}
## Les trois prochaines semaines

{table(soon)}

## Ensuite

| Semaine du | Publications | Contenu |
| --- | --- | --- |
{ahead or '| | 0 | Rien de prévu |'}

## Dates à préparer

| Événement | Date | Certitude | Commencer le |
| --- | --- | --- | --- |
{events}

## Équilibre, quatre semaines avant et après

| Pilier | Nombre | Part | Visé |
| --- | --- | --- | --- |
{mix}

{total} publications comptées ; une série compte une fois par semaine.

## Publié récemment

{table(done)}

## Idées en réserve

{chr(10).join(f"- {item['sujet']} ({item['pilier']}, `{item['id']}`)" for item in ideas) or 'Aucune.'}
""", encoding="utf-8")
    return late, soon


def store(items):
    items.sort(key=lambda item: (item["date"], item.get("heure", ""), item["id"]))
    save("publications.json", items)
    write_calendar(items)


def find(items, identifier):
    for item in items:
        if item["id"] == identifier:
            return item
    sys.exit(f"Aucune publication « {identifier} ».")


# ── Commands ─────────────────────────────────────────────────────────


def warn_worktree():
    listing = subprocess.run(["git", "-C", str(REPO), "worktree", "list", "--porcelain"],
                             capture_output=True, text=True).stdout
    first = re.search(r"^worktree (.+)$", listing, re.M)
    if first and pathlib.Path(first.group(1)).resolve() != REPO.resolve():
        print(f"ATTENTION : copie de travail. La mémoire à jour est dans {first.group(1)}/docs/communication\n")


def show_state(state, changes, failed):
    print(f"Projet, vérifié le {state.get('verifie_le', 'jamais')} : "
          f"Android {state.get('android_version')} ({state.get('android_note')}, {state.get('android_avis')} avis), "
          f"iPhone {state.get('ios_version')} ({state.get('ios_note')}, {state.get('ios_avis')} notes), "
          f"{state.get('sourates_audio')} sourates en audio, quiz {'OUVERT' if state.get('quiz_enabled') else 'fermé'}.")
    if failed:
        print("  Non vérifié, derniers faits connus gardés : " + ", ".join(failed))
    for change in changes:
        print("  CHANGÉ : " + change)
    if changes:
        print("  → Relire memoire/fonctionnalites.json avant d'écrire.")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("bilan")
    commands.add_parser("etat")
    commands.add_parser("ajouter").add_argument("fichier")
    commands.add_parser("verifier").add_argument("ids", nargs="*")
    status = commands.add_parser("statut")
    status.add_argument("id")
    status.add_argument("statut", choices=STATUSES)
    status.add_argument("--raison", default="")
    status.add_argument("--refuse", action="store_true", help="refused by Saliou: never propose it again")
    status.add_argument("--date")
    status.add_argument("--lien")
    edit = commands.add_parser("modifier")
    edit.add_argument("id")
    edit.add_argument("valeurs", nargs="+")
    close = commands.add_parser("regler")
    close.add_argument("id")
    close.add_argument("reponse", nargs="*")
    programme = commands.add_parser("programme")
    programme.add_argument("depart", nargs="?")
    programme.add_argument("--confirme", action="store_true", help="Saliou said that everything is finished")
    move = commands.add_parser("decaler")
    move.add_argument("serie")
    move.add_argument("jours", type=int)
    results = commands.add_parser("resultats")
    results.add_argument("id")
    results.add_argument("valeurs", nargs="*")
    results.add_argument("--lecon")
    commands.add_parser("chercher").add_argument("mots", nargs="+")
    commands.add_parser("verset").add_argument("references", nargs="+")
    options = parser.parse_args()
    items = publications()

    if options.command == "etat":
        show_state(*refresh())

    elif options.command == "bilan":
        warn_worktree()
        show_state(*refresh())
        late, soon = write_calendar(items)
        draft = provisional()
        if draft:
            print(f"\nPLAN PROVISOIRE : {draft['quoi']}")
        print(f"\n{'Dates passées, à replacer' if draft else 'En retard'} : {len(late)}")
        groups = {}
        for item in late:
            groups.setdefault(item.get("serie") or item["id"], []).append(item)
        for name, group in groups.items():
            print(f"  {group[0]['date']} {name}" + (f" : {len(group)} depuis cette date" if len(group) > 1 else "")
                  + f" ({LABELS[group[0]['statut']]})")
        if late and not draft:
            print("  → Demander à Saliou si c'est publié, avant de proposer la suite.")
        week = [item for item in soon if day(item["date"]) <= today() + dt.timedelta(7)]
        print(f"\nSept prochains jours : {len(week)}")
        for item in week:
            print(f"  {show_day(day(item['date']))} {item.get('heure', '')} "
                  f"[{LABELS[item['statut']]}] {', '.join(item['reseaux'])} : {item['sujet']}")
        near = [item for item in items if item["statut"] == "idee"
                and abs((day(item["date"]) - today()).days) <= 14]
        if near:
            print("\nIdées en réserve pour ces jours-ci :")
        for item in near:
            print(f"  {item['date']} {item['id']} : {item['sujet']}")
        events = [(event, (day(event["date"]) - today()).days) for event in load("evenements.json", [])]
        events = [(event, left) for event, left in events if 0 <= left <= event["preparer_jours"] + 7]
        if events:
            print("\nDates à préparer maintenant :")
        for event, left in events:
            print(f"  {event['nom']} dans {left} j ({event['certitude']})")
        if open_points():
            print("\nÀ régler avec Saliou :")
        for point in open_points():
            print(f"  {point['id']} : {point['quoi']}")
        history = load("mesures.json", [])
        if len(history) > 1:
            first, last = history[0], history[-1]
            print(f"\nDepuis le {first['date']} : avis Android {first['android_avis']} → {last['android_avis']}, "
                  f"notes iPhone {first['ios_avis']} → {last['ios_avis']}")
        shares, total = balance(items)
        print("\nÉquilibre : " + ", ".join(f"{name} {share} % (visé {aim})" for name, _, share, aim in shares))
        waiting = [item for item in items if item["statut"] == "publie" and not item.get("resultats")
                   and day(item["date"]) <= today() - dt.timedelta(3)]
        if waiting:
            print(f"\nRésultats à relever : {', '.join(item['id'] for item in waiting[:8])}")
        lessons = [item for item in items if item.get("lecon")][-5:]
        for item in lessons:
            print(f"Leçon ({item['id']}) : {item['lecon']}")

    elif options.command == "ajouter":
        source = sys.stdin.read() if options.fichier == "-" else pathlib.Path(options.fichier).read_text("utf-8")
        added = json.loads(source)
        added = added if isinstance(added, list) else [added]
        known = {item["id"] for item in items}
        for item in added:
            item.setdefault("statut", "propose")
            if item["statut"] not in ("idee", "propose"):
                sys.exit("Une nouvelle publication est « idee » ou « propose » : seul Saliou valide.")
            if not item.get("date"):
                sys.exit("Date manquante : même une idée demande une date approximative, pour être rangée.")
            if not item.get("id"):
                words = "-".join(plain(item["sujet"]).split()[:5])
                item["id"] = f"{item['date']}-{item['reseaux'][0]}-{words}"
            if item["id"] in known:
                sys.exit(f"Identifiant déjà pris : {item['id']}")
            known.add(item["id"])
        results = check_all(items + added, added)
        print_checks(results)
        if any(level == "bloquant" for item, problems in results if item["statut"] == "propose"
               for level, _ in problems):
            sys.exit("Rien n'a été ajouté : corriger ce qui est bloquant.")
        store(items + added)
        print(f"{len(added)} ajoutée(s).")

    elif options.command == "verifier":
        chosen = [find(items, name) for name in options.ids] or [
            item for item in items if item["statut"] in ("propose", "valide")]
        sys.exit(1 if print_checks(check_all(items, chosen)) else 0)

    elif options.command == "statut":
        item = find(items, options.id)
        if options.statut in ("valide", "publie"):
            if print_checks(check_all(items, [item])) and options.statut == "valide":
                sys.exit("Non validée : corriger ce qui est bloquant.")
            for point in open_points(item):
                print(f"  À RÉGLER  {point['quoi']} ({point['id']})")
        if options.date:
            day(options.date)
            item["date"] = options.date
        elif options.statut == "publie":
            item["date"] = min(today().isoformat(), item["date"])
        item["statut"] = options.statut
        item[f"{options.statut}_le"] = item["date"] if options.statut == "publie" else today().isoformat()
        if options.statut == "abandonne":
            item["raison"], item["refuse"] = options.raison, options.refuse
        if options.lien:
            item["lien"] = options.lien
        store(items)
        print(f"{item['id']} : {LABELS[item['statut']]}")

    elif options.command == "modifier":
        item = find(items, options.id)
        before = dict(item)
        for value in options.valeurs:
            key, _, text = value.partition("=")
            if key in ("id", "statut", "resultats") or key.endswith("_le"):
                sys.exit(f"« {key} » ne se modifie pas ici.")
            item[key] = text.split(",") if key in ("reseaux", "fonctions", "reperes") else (
                json.loads(text) if key == "hadith" else text)
        if item["date"] != before["date"]:
            day(item["date"])
        problems = print_checks(check_all(items, [item]))
        if problems and item["statut"] not in ("idee", "publie", "abandonne"):
            sys.exit("Rien n'a changé : corriger ce qui est bloquant.")
        if item["statut"] == "valide":
            item["statut"] = "propose"
            print("Elle était validée : elle repasse « à valider », Saliou n'a pas vu cette version.")
        store(items)

    elif options.command == "programme":
        known = load("programme.json", {})
        if not options.depart:
            print(f"Départ {'confirmé' if known.get('confirme') else 'prévisionnel'} : {show_day(day(known['depart']))}")
            return
        start = day(options.depart)
        if start.weekday() != 4:
            sys.exit("Le jour 1 est un vendredi : les questions tombent alors le jeudi, et Al-Kahf un vendredi.")
        moved = start_programme(items, start, options.confirme)
        store(items)
        last = max(day(item["date"]) for item in moved)
        print(f"{len(moved)} dates {'fixées' if options.confirme else 'prévues'}, jusqu'au {show_day(last)}.")
        for item in moved:
            if item.get("evenement") and day(item["date"]) < start:
                print(f"  ATTENTION : {item['id']} tombe avant le départ ({item['date']}) : l'abandonner ?")
            if item.get("saison") and not in_event(day(item["date"]), "Ramadan 1448", "Korité"):
                print(f"  ATTENTION : {item['id']} parle du Ramadan et sort en dehors ({item['date']}).")
        print("  À refaire : la vidéo 20 (sa date se voit), puis tools/dossiers.py.")

    elif options.command == "decaler":
        moved = [item for item in items if item.get("serie") == options.serie
                 and item["statut"] in ("propose", "valide")]
        if not moved:
            sys.exit(f"Rien à décaler dans « {options.serie} ».")
        old = min(day(item["date"]) for item in moved), max(day(item["date"]) for item in moved)
        new = tuple(limit + dt.timedelta(options.jours) for limit in old)
        for item in moved:
            item["date"] = (day(item["date"]) + dt.timedelta(options.jours)).isoformat()
        store(items)
        print(f"{len(moved)} publication(s) décalée(s) de {options.jours} j : "
              f"du {show_day(new[0])} au {show_day(new[1])}.")
        for event in load("evenements.json", []):
            if new[0] <= day(event["date"]) <= new[1] and not old[0] <= day(event["date"]) <= old[1]:
                print(f"  ATTENTION : la série passe maintenant sur {event['nom']} "
                      f"({show_day(day(event['date']))}, {event['certitude']}).")
        for item in items:
            if item.get("campagne") == options.serie and item["statut"] in ("idee", "propose", "valide"):
                print(f"  Liée, non décalée : {item['id']} ({item['date']})")
        for path in [HOME / "STRATEGIE.md", *sorted((HOME / "contenus").glob("*.md"))]:
            for line, text in enumerate(path.read_text(encoding="utf-8").splitlines(), 1):
                if any(re.search(rf"\b{long_day(limit)}\b", text) for limit in old):
                    print(f"  Ancienne date : {path.name}:{line} {text.strip()[:90]}")
        print("  Images datées : à refaire dans visuels/.")

    elif options.command == "regler":
        points = load("a-regler.json", [])
        for point in points:
            if point["id"] == options.id:
                point["regle_le"], point["reponse"] = today().isoformat(), " ".join(options.reponse)
                save("a-regler.json", points)
                print(f"Réglé : {point['quoi']}")
                break
        else:
            sys.exit("Points ouverts : " + (", ".join(point["id"] for point in open_points()) or "aucun"))

    elif options.command == "resultats":
        item = find(items, options.id)
        if item["statut"] != "publie":
            sys.exit("Pas de résultats pour une publication qui n'est pas publiée.")
        pairs = dict(value.split("=", 1) for value in options.valeurs)
        item.setdefault("resultats", {}).update(
            {key: int(value) if value.isdigit() else value for key, value in pairs.items()})
        if options.lecon:
            item["lecon"] = options.lecon
        store(items)
        print(f"{item['id']} : {item['resultats']}")

    elif options.command == "verset":
        verses = translation()
        for reference in options.references:
            wanted = re.fullmatch(r"(\d+):(\d+)(?:-(\d+))?", reference)
            if not wanted:
                sys.exit(f"« {reference} » : écrire 14:4 ou 1:1-7.")
            surah, first, last = (int(part) if part else None for part in wanted.groups())
            for verse in range(first, (last or first) + 1):
                print(f"{surah}:{verse} (traduction Muhammad Hamidullah)\n" + verses.get(
                    (surah, verse), "Introuvable : vérifier la référence, ou lancer « fvm flutter pub get »."))

    elif options.command == "chercher":
        wanted = set(plain(" ".join(options.mots)).split())
        texts = {item["id"]: plain(" ".join([item["sujet"], item["accroche"], *item.get("reperes", []),
                                             *item.get("fonctions", []), *(texts_of(item) or [])]))
                 for item in items}
        found = [item for item in items if all(word in texts[item["id"]] for word in wanted)]
        if not found:
            print("Jamais traité.")
        for item in found:
            print(f"{item['date']} [{LABELS[item['statut']]}] {item['id']} : {item['sujet']}")


if __name__ == "__main__":
    main()
