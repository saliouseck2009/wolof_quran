#!/usr/bin/env python3
"""Writes contenus/voix-des-videos.md: what every video says, second by second.

Read from each videos/*/montage.json, so it always matches the finished video.
Run it again after any new edit:  python3 -B docs/communication/tools/textes.py
"""

import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
HEAD = """# Ta voix sur les vidéos

Page faite par `tools/textes.py` à partir des vidéos : ne pas la modifier à la main.

**Ta voix n'est pas obligatoire** : les textes à l'écran suffisent. Si tu parles, dis le sens en wolof, dans le temps donné. **Quand on entend un verset, on se tait.**
"""


def seconds(value):
    return f"{value:.1f}".replace(".0", "").replace(".", ",")


def plain(text):
    return " ".join(re.sub(r"[\[\]]", "", text).split())


def rows(montage):
    lines = [(t["de"], t["a"], plain(t["texte"])) for t in montage["textes"]]
    end = montage["fin"]
    lines.append((end["de"], end["de"] + end["duree"], plain(end["texte"])))
    return lines


def main():
    out = [HEAD]
    for path in sorted(ROOT.glob("videos/*/montage.json")):
        montage = json.loads(path.read_text(encoding="utf-8"))
        name = path.parent.name
        lines = rows(montage)
        out.append(f"## {int(name.split('-')[1])}. {lines[0][2]}\n")
        out.append(f"[{montage['sortie']}](../videos/{name}/{montage['sortie']}), {round(lines[-1][1])} secondes.\n")
        if montage.get("sons") or montage.get("resultat"):
            out.append("**On entend un verset dans cette vidéo** : laisse-le passer en entier.\n")
        out.append("| Temps | À l'écran |\n| --- | --- |")
        out += [f"| {seconds(a)} à {seconds(b)} s | {text} |" for a, b, text in lines]
        out.append("")
    target = ROOT / "contenus" / "voix-des-videos.md"
    target.write_text("\n".join(out), encoding="utf-8")
    print(target)


if __name__ == "__main__":
    main()
