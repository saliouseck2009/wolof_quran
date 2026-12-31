#!/usr/bin/env python3
"""Copies the French translation shown by the reader into the quiz content.

    python3 docs/quiz/tools/traduction_app.py

The source is the package `quran` (Muhammad Hamidullah), copied letter for
letter into textes/hamidullah-fr-app.json, which build_content.py reads. The
verses of the reminders and of the supplications are then copied from it. The
part of a verse said as a supplication (`fr_invocation`) is only checked: a
person chooses where it starts and stops.
Run it again when the package changes; sourced_texts_test.dart checks the result.
"""
import json
import re
import sys
from pathlib import Path
from urllib.parse import unquote, urlparse

from relecture import QUIZ, ROOT, load

TEXT = QUIZ / 'textes/hamidullah-fr-app.json'


def package_french():
    config = json.loads((ROOT / '.dart_tool/package_config.json').read_text('utf-8'))
    package = next(p for p in config['packages'] if p['name'] == 'quran')
    root = Path(unquote(urlparse(package['rootUri']).path))
    text = (root / 'lib/translations/fr_hamidullah.dart').read_text('utf-8')
    quoted = r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\''
    verses = {}
    for surah, ayah, content in re.findall(
            r'"surah_number":\s*(\d+),\s*"verse_number":\s*(\d+),\s*"content":\s*((?:(?:'
            + quoted + r')\s*)+)', text):
        joined = ''.join(part[1:-1] for part in re.findall(quoted, content))
        verses[f'{surah}:{ayah}'] = re.sub(r'\\(.)', r'\1', joined)
    assert len(verses) == 6236, len(verses)
    return verses


def one_space(text):
    return re.sub(r'\s+', ' ', text).strip()


def main():
    verses = package_french()
    TEXT.write_text(json.dumps({
        '_info': 'Traduction française de Muhammad Hamidullah du package quran, celle que '
                 'l’app montre dans la lecture du Coran. Copiée lettre pour lettre par '
                 'tools/traduction_app.py : ne rien corriger ici.',
        'versets': verses}, ensure_ascii=False, indent=0) + '\n', 'utf-8')
    wrong = []
    for name, field in (('rappels_v2', 'fr'), ('duaas_v2', 'fr_verset')):
        path = f'rappels/{name}.json'
        cards = load(path)
        for card in cards:
            card[field] = one_space(' '.join(
                verses[f"{card['sourate']}:{ayah}"]
                for ayah in range(card['verset_debut'], card['verset_fin'] + 1)))
            if card.get('fr_invocation', '') not in card[field]:
                wrong.append(card['id'])
        (QUIZ / path).write_text(json.dumps(cards, ensure_ascii=False, indent=2), 'utf-8')
    if wrong:
        sys.exit('fr_invocation à reprendre dans le verset : ' + ', '.join(wrong))


if __name__ == '__main__':
    main()
