#!/usr/bin/env python3
"""Write montage.json from a short scenario, the timing computed from the words to read.

  scenario.py videos/<folder>/scenario.txt

One line per moment, read from top to bottom; `|` cuts a text into two lines, [brackets] put words in gold:
  depart: ouvrir /surahs ; attendre 1            what is done before filming (see filmer.py)
  > On vous cite|[36:58] ?                       a text without number
  1 Tapez [36:58]                                a numbered step
    toucher ["icon f579", 2] loupe=2 puis=1.4    a gesture during the text above; also glisser, ecrire, ouvrir, avion, attendre
    montrer "Heure du rappel" 2.2                brings something closer, for so many seconds
  fin: Quel verset|[garderez-vous] ?
  resultat: resultat.mp4                         the video made by the app, during the text above
  sons: recitation.mp3 geste=3 apres=0.3         a sound, dated from a gesture
Extra `name=value` go to montage.json as they are (loupe, rayon, zone, x, y, marge, vitesse, vers, puis…).
"""
import json
import pathlib
import re
import subprocess
import sys

READ = 0.055  # seconds for each letter of a text, before the finger comes


def value(text):
    try:
        return json.loads(text)
    except ValueError:
        return text


def words(line):
    """The first word, the target (a label, or JSON), then name=value."""
    command, _, rest = line.partition(" ")
    rest, target = rest.strip(), None
    if rest[:1] == "[":
        end = rest.index("]") + 1
        target, rest = json.loads(rest[:end]), rest[end:]
    elif rest[:1] == '"':
        end = rest.index('"', 1) + 1
        target, rest = rest[1:end - 1], rest[end:]
    elif rest and "=" not in rest.split(" ", 1)[0]:
        target, _, rest = rest.partition(" ")
        target = value(target)
    options, plain = {}, []
    for part in re.findall(r"\w+=\[[^\]]*\]|\w+=\"[^\"]*\"|\S+", rest):
        name, equal, given = part.partition("=")
        if equal:
            options[name] = value(given)
        else:
            plain.append(value(part))
    return command, target, options, plain


def main(name):
    path = pathlib.Path(name)
    plan = {"sortie": path.parent.name + ".mp4", "depart": [], "gestes": [], "montre": [], "sons": [], "textes": []}
    now = 0.0
    ready = 0.0  # when the text on screen has been read

    def close():
        if plan["textes"]:
            plan["textes"][-1]["a"] = round(max(now, ready) - 0.1, 2)

    for line in path.read_text("utf-8").splitlines():
        line = line.split(" #")[0].strip()
        if not line or line.startswith("#"):
            continue
        if line.startswith("depart:"):
            plan["depart"] += [step.strip() for step in line[7:].split(";") if step.strip()]
        elif line.startswith("fin:"):
            now = max(now, ready)
            close()
            plan["fin"] = {"de": round(now, 2), "duree": 3.7, "texte": line[4:].strip().replace("|", "\n")}
        elif line.startswith("resultat:"):  # the video or image made by the app, shown for its whole length under the text above
            made = line[9:].split()
            length = float(made[1]) if len(made) > 1 else float(subprocess.run(
                ["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path.parent / made[0])], capture_output=True, text=True).stdout)
            start = plan["textes"][-1]["de"]
            plan["resultat"] = {"video": made[0], "de": round(start, 2), "duree": round(length, 2)}
            now = ready = start + length + 0.2
        elif line.startswith("sons:"):
            parts = line[5:].split()
            options = dict(part.split("=") for part in parts[1:])
            plan["sons"].append({"fichier": parts[0], "a": round(plan["gestes"][int(options["geste"]) - 1]["a"] + float(options.get("apres", 0.3)), 2)})
        elif line[0] == ">" or line[0].isdigit():
            now = max(now, ready)
            close()
            number, _, text = line.partition(" ")
            text = text.strip().replace("|", "\n")
            plan["textes"].append({"de": round(now, 2), "a": 0, **({} if number == ">" else {"etape": int(number)}), "texte": text})
            ready = now + max(1.5, 0.7 + READ * len(text)) + (0.5 if now == 0 else 0)
        else:
            command, target, options, plain = words(line)
            if command == "attendre":
                now = max(now, ready) + float(target)
                ready = now
            elif command == "montrer":
                start = max(now + 0.3, ready - 1.2)
                if isinstance(target, (int, float)):  # a place given by `zone`
                    target, plain = None, [target]
                length = plain[0] if plain else 2.0
                plan["montre"].append({"de": round(start, 2), "a": round(start + length, 2), **({} if target is None else {"cible": target}), "loupe": 1.08, **options})
                now = start + length + 0.2
            else:
                wait = options.pop("puis", 1.4)
                before = options.pop("avant", None)
                at = max(ready, now + 0.9) if before is None else now + before
                gesture = {"a": round(at, 2)}
                if command == "toucher":
                    if isinstance(target, (int, float)):  # a place, with `zone` for what grows
                        gesture.update(x=target, y=plain[0])
                    elif target is not None:
                        gesture["cible"] = target
                    gesture["loupe"] = 1.08
                elif command == "glisser":
                    gesture.update(x=target, y=plain[0], glisse=plain[1:3], appui=0.7)
                elif command == "ecrire":
                    gesture["frappe"] = str(target)
                elif command == "ouvrir":
                    gesture["ouvre"] = target
                elif command == "avion":
                    gesture["avion"] = target != "non"
                else:
                    sys.exit(f"Inconnu : {line}")
                gesture.update(options, puis=wait)
                plan["gestes"].append(gesture)
                now = at + wait + (len(str(target)) * options.get("rythme", 0.16) if command == "ecrire" else 0)
                ready = now
    for name in ("montre", "sons"):
        if not plan[name]:
            del plan[name]
    out = ["{"]
    for index, (name, item) in enumerate(plan.items()):
        end = "," if index < len(plan) - 1 else ""
        if name in ("gestes", "montre", "sons", "textes"):
            out.append(f'  "{name}": [\n' + ",\n".join("    " + json.dumps(one, ensure_ascii=False) for one in item) + f"\n  ]{end}")
        else:
            out.append(f'  "{name}": {json.dumps(item, ensure_ascii=False)}{end}')
    (path.parent / "montage.json").write_text("\n".join(out) + "\n}\n", "utf-8")
    end = plan["fin"]
    print(f"{path.parent.name} : {end['de'] + end['duree']:.1f} s, {len(plan['gestes'])} gestes")


if __name__ == "__main__":
    for name in sys.argv[1:]:
        main(name)
