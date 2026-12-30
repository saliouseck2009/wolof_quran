"""Prepare the filming copy of the app (see app_de_tournage.sh): ouvrir_tout.py <project> <copy>

Adds the remote control, mutes the sound, and opens every game and every reciter inside the copy only.
Each change says what it expects to find: when the app has changed, the message names the file to adapt.
"""
import gzip
import hashlib
import json
import pathlib
import re
import shutil
import sys
import urllib.request

repo, copy = map(pathlib.Path, sys.argv[1:])


def edit(name, *changes):
    path = copy / name
    text = path.read_text()
    for before, after in changes:
        if before not in text:
            raise SystemExit(f"{name} a changé, à adapter : {before!r}")
        text = text.replace(before, after, 1)
    path.write_text(text)


edit("lib/main.dart",
     ("import 'package:flutter/material.dart';",
      "import 'package:flutter/material.dart';\nimport 'package:wolof_quran/film_driver.dart';"),
     ("WidgetsFlutterBinding.ensureInitialized();", "WidgetsFlutterBinding.ensureInitialized();\n  unawaited(startFilmDriver());"))
edit("lib/presentation/utils/quiz_entry_visibility.dart", ("kDebugMode ||", "true ||"))
edit("lib/presentation/views/quiz/quiz_home_page.dart", ("if (kDebugMode || quizPrototypeEnabled)", "if (quizPrototypeEnabled)"))
# The keyboard opens on its digits: filmer.py types a verse number and cannot touch the keyboard.
edit("lib/presentation/widgets/app_search_bar.dart", ("child: TextField(", "child: TextField(keyboardType: TextInputType.datetime,"))

# The verse of the day is drawn at random: here the same ones, in the same order at each start.
edit("lib/presentation/cubits/daily_inspiration_cubit.dart",
     ("    final random = Random();", "    if (filmVerses.isNotEmpty) return filmVerses.removeAt(0);\n    final random = Random();"),
     ("import ", "import 'package:wolof_quran/film_driver.dart';\nimport "))

# Silent: a simulated iPhone plays through the Mac's speakers. The recitation is added when editing.
players = 0
for path in (copy / "lib").rglob("*.dart"):
    text = path.read_text()
    changed = re.sub(r"(?<![\w.])AudioPlayer\(((?:[^()]|\([^()]*\))*)\)(?=[;,\s)])(?!\s*(?:async|\{|=>))", r"(AudioPlayer(\1)..setVolume(0))", text)
    if changed != text:
        players += 1
        path.write_text(changed)
if not players:
    raise SystemExit("Aucun lecteur audio trouvé : à adapter")

# The content of the quiz comes with the copy, with every game open.
content = copy / "assets/quiz_test"
shutil.copytree(repo / "docs/quiz/dist", content)
manifest = json.loads((content / "manifest.json").read_text())
entry = next(pack for pack in manifest["packs"] if pack["id"] == "regles")
rules = json.loads(gzip.decompress((content / entry["fichier"]).read_bytes()))
# At each start the app shows the games open to everyone; `filmer.py jeux tous` shows the others.
public = [game for game, rule in rules["jeux"].items()
          if rule["active"] and rule.get("vague", rules["vagues_actives"][0]) in rules["vagues_actives"]]
print("Jeux ouverts au public :", ", ".join(public))
edit("lib/domain/entities/quiz/quiz_rules.dart",
     ("import ", "import 'package:wolof_quran/film_driver.dart';\nimport "),
     ("    if (game == null || !game.active) return false;",
      f"    if (!filmEveryGame && !const {public!r}.contains(gameId)) return false;\n    if (game == null || !game.active) return false;"))
rules["vagues_actives"] = [1, 2, 3]
for game, rule in rules["jeux"].items():
    if game != "epreuve":  # replaced by the mastery path
        rule["active"] = True
raw = json.dumps(rules, ensure_ascii=False).encode()
digest = hashlib.sha256(raw).hexdigest()
packed = gzip.compress(raw)
(content / entry["fichier"]).unlink()
entry.update(version=digest[:12], fichier=f"packs/regles-{digest[:12]}.json.gz", sha256_json=digest, octets_json=len(raw), octets_gz=len(packed))
(content / entry["fichier"]).write_bytes(packed)
manifest["version_contenu"] += "-film"
(content / "manifest.json").write_text(json.dumps(manifest, ensure_ascii=False))
for pack in (content / "packs").iterdir():
    pack.rename(content / (pack.name + ".bin"))  # Android would unpack a .gz by itself
(content / "packs").rmdir()
# What can be heard: the list online, and the reciters not published yet.
with urllib.request.urlopen("https://github.com/saliouseck2009/algo-practice/raw/refs/heads/main/availability.json", timeout=30) as answer:
    heard = json.load(answer)
known = {reciter["id"] for reciter in heard["reciters"]}
heard["reciters"] += [reciter for reciter in json.loads((repo / "docs/quiz/recitateurs/fichiers/archives/availability.json").read_text())["reciters"]
                      if reciter["id"] not in known]
(content / "availability.json").write_text(json.dumps(heard, ensure_ascii=False))
edit("pubspec.yaml", ("    - assets/icon/\n", "    - assets/icon/\n    - assets/quiz_test/\n"))
(copy / "lib/film_content.dart").write_text("""import 'package:flutter/services.dart';

import 'data/datasources/quiz/quiz_content_source.dart';

class FilmContentSource extends QuizContentSource {
  @override
  Future<List<int>> read(String relativePath) async {
    final name = relativePath.split('/').last;
    final data = await rootBundle.load(
      'assets/quiz_test/${name.endsWith('.gz') ? '$name.bin' : name}',
    );
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }
}
""")
path = copy / "lib/service_locator.dart"
text = path.read_text()
start = text.index("HttpQuizContentSource(")
end, depth = start + len("HttpQuizContentSource("), 1
while depth:
    depth += (text[end] == "(") - (text[end] == ")")
    end += 1
path.write_text("import 'film_content.dart';\n" + text[:start] + "FilmContentSource()" + text[end:])

# The question on screen, so that filmer.py can give the right answer (`bonne`).
for name in ("lib/presentation/cubits/quiz/quiz_game_cubit.dart", "lib/domain/entities/quiz/duel_match.dart"):
    path = copy / name
    text, found = re.subn(r"(QuizItem\??) get item\s*=>\s*", r"\1 get item => filmItem = ", path.read_text())
    if found != 1:
        raise SystemExit(f"{name} a changé, à adapter : la question à l'écran")
    path.write_text("import 'package:wolof_quran/film_driver.dart';\n" + text)

# The reciters: the list comes with the copy, and filmer.py opens the switch (`voix oui`).
edit("lib/service_locator.dart",
     ("received: () => remoteConfigService.separateAudio,", "received: () => filmSeparateAudio,"),
     ("receptions: remoteConfigService.separateAudioChanges,", "receptions: filmSeparateAudioChanges.stream,"),
     ("import 'film_content.dart';\n", "import 'film_content.dart';\nimport 'film_driver.dart';\n"))
edit("lib/data/datasources/remote_config_service.dart",
     ("defaultReciterFromJson(json[defaultReciterKey]);",
      "defaultReciterFromJson(json[defaultReciterKey] ?? const {'id': 'husary', 'mode': 'arabic_wolof'});"),
     # The Ramadan look, with the dates planned for the Gist: seen once the phone is at the eve of the first day.
     ("SeasonalThemeConfig.fromJson(json[seasonalThemeKey]);",
      "SeasonalThemeConfig.fromJson(const {'id': 'ramadan', 'enabled': true, 'start': '2027-02-08', 'end': '2027-03-09', 'eid_end': '2027-03-11'});"))
edit("lib/data/datasources/audio_availability_remote_data_source.dart",
     ("import 'package:dio/dio.dart';\n", "import 'package:dio/dio.dart';\nimport 'package:flutter/services.dart' show rootBundle;\n"),
     ("    final response = await _dio.get(_manifestUrl);\n\n    dynamic payload = response.data;",
      "    dynamic payload = await rootBundle.loadString(\n      'assets/quiz_test/availability.json',\n      cache: false,\n    );"))

# Android: signed with the debug key, nothing sent to Crashlytics.
path = copy / "android/app/build.gradle.kts"
text = path.read_text()
start = text.index('        create("release"){')
path.write_text(text[:start] + text[text.index("        }\n", start) + 10:])
upload = "configure<com.google.firebase.crashlytics.buildtools.gradle.CrashlyticsExtension> { mappingFileUploadEnabled = false }"
edit("android/app/build.gradle.kts",
     ('signingConfigs.getByName("release")', 'signingConfigs.getByName("debug")'),
     ("isMinifyEnabled = true", "isMinifyEnabled = false" + ("\n            " + upload if "crashlytics" in text else "")),
     ("isShrinkResources = true", "isShrinkResources = false"))
