#!/bin/bash
# Build a copy of the app that runs three times slower, only to film it:
#   app_de_tournage.sh <commit|ici> <empty folder> [iphone|android]
# `ici` takes the project as it is on the disk, with what is not committed yet.
# Played back three times faster (see filmer.py), each movement has enough images to look fluid.
# It also listens to filmer.py on this computer (scene/film_driver.dart.txt).
# Every game and every reciter is open in the copy, as in the trial app (scene/ouvrir_tout.py): nothing changes online.
# The copy never touches the project, sends no statistics, is signed with the debug key and must not be shared.
set -euo pipefail
commit=$1 copy=$2 phone=${3:-iphone}
repo=$(cd "$(dirname "$0")/../../.." && pwd)
tools="$repo/docs/communication/tools"
[ -z "$(ls -A "$copy" 2>/dev/null)" ] || { echo "Le dossier $copy n'est pas vide."; exit 1; }
mkdir -p "$copy"
copy=$(cd "$copy" && pwd)
if [ "$commit" = ici ]; then
  (cd "$repo" && git ls-files -co --exclude-standard -z -- lib assets fonts android ios packages pubspec.yaml pubspec.lock l10n.yaml analysis_options.yaml .fvmrc |
    while IFS= read -r -d '' file; do [ -e "$file" ] && printf '%s\0' "$file"; done | rsync -a --from0 --files-from=- ./ "$copy/")
else
  git -C "$repo" archive "$commit" | tar -x -C "$copy"
fi
# Kept as .txt in the project, so that `flutter analyze` leaves it alone.
cp "$tools/scene/film_driver.dart.txt" "$copy/lib/film_driver.dart"
python3 -B "$tools/scene/ouvrir_tout.py" "$repo" "$copy"
cd "$copy"
flutter=$(python3 -c "import json; print(json.load(open('.fvmrc'))['flutter'])")
flutter="$HOME/fvm/versions/$flutter/bin/flutter"
if [ -n "${SANS_CONSTRUIRE:-}" ]; then
  echo "$copy"
elif [ "$phone" = android ]; then
  "$flutter" build apk --release --target-platform android-arm64 --dart-define=ANALYTICS=false
  echo "$copy/build/app/outputs/flutter-apk/app-release.apk"
else
  "$flutter" build ios --simulator --debug --dart-define=ANALYTICS=false
  echo "$copy/build/ios/iphonesimulator/Runner.app"
fi
