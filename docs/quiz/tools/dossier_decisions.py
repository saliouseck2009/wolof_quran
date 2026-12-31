#!/usr/bin/env python3
"""Builds the folder to give to an agent that has an Islamic library.

    python3 docs/quiz/tools/dossier_decisions.py
    (into build/verification-islamique, and its zip)

The decisions still open on the reminders (same list as relecture_decisions.py)
and the supplications of the Quran, with relecture/MISSION-DECISIONS.md.
Changes no content, deletes nothing: once the answers are there, it stops.
"""
import json
import shutil
import sys

from relecture import QUIZ, ROOT, load
from relecture_decisions import items

OUT = ROOT / 'build/verification-islamique'


def around(ref, verses):
    surah, span = ref.split(':')
    first, last = int(span.split('-')[0]), int(span.split('-')[-1])

    def pick(numbers):
        return {f'{surah}:{a}': verses[f'{surah}:{a}'] for a in numbers
                if f'{surah}:{a}' in verses}
    return {'avant': pick(range(first - 2, first)),
            'apres': pick(range(last + 1, last + 3))}


def reminders(verses):
    return [{
        'id': item['id'], 'ref': item['ref'], 'genre': item['genre'],
        'titre': item['titre'], 'ar': item['ar'], 'fr': item['fr'],
        **around(item['ref'], verses),
        'sources_du_premier_relecteur': item['liens'],
        'points': [{key: d[key] for key in ('champ', 'actuel', 'propose', 'raison')}
                   for d in item['decisions']],
    } for part in items() for item in part]


def supplications(verses):
    rows = []
    for card in load('rappels/duaas_v2.json'):
        first, last = card['verset_debut'], card['verset_fin']
        ref = f"{card['sourate']}:{first}" + (f'-{last}' if last != first else '')
        rows.append({
            'id': card['id'], 'ref': ref, 'titre': card['titre'],
            'qui': card['qui'], 'contexte': card['contexte'] or '',
            **{key: card[key] for key in (
                'ar_verset', 'fr_verset', 'ar_invocation', 'fr_invocation')},
            **around(ref, verses)})
    return rows


def main():
    if list(OUT.glob('resultats-*.json')):
        sys.exit(f'Answers are in {OUT}: move them first.')
    verses = load('textes/hamidullah-fr-app.json')['versets']
    files = {'rappels': reminders(verses), 'invocations': supplications(verses)}
    OUT.mkdir(parents=True, exist_ok=True)
    for name, rows in files.items():
        assert len({r['id'] for r in rows}) == len(rows), name
        lines = ',\n'.join(json.dumps(r, ensure_ascii=False) for r in rows)
        (OUT / f'{name}.json').write_text(f'[\n{lines}\n]\n', 'utf-8')
    points = sum(len(r['points']) for r in files['rappels'])
    text = (QUIZ / 'relecture/MISSION-DECISIONS.md').read_text('utf-8')
    for key, value in {'%RAPPELS%': len(files['rappels']), '%DECISIONS%': points,
                       '%INVOCATIONS%': len(files['invocations'])}.items():
        text = text.replace(key, str(value))
    (OUT / 'MISSION.md').write_text(text, 'utf-8')
    print(len(files['rappels']), 'rappels,', points, 'points,',
          len(files['invocations']), 'invocations')
    print(shutil.make_archive(str(OUT), 'zip', OUT.parent, OUT.name))


if __name__ == '__main__':
    main()
