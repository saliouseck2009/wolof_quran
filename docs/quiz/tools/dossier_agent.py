#!/usr/bin/env python3
"""Builds the folders to give to an agent that proofreads the content.

    python3 docs/quiz/tools/dossier_agent.py        (into build/relecture-agent)

One folder and one zip per mission: the instructions of `relecture/MISSION-*.md`
and every text to read, so the agent needs neither the repository nor the app.
Reads the built packs: run build_content.py first. Changes no content.
"""
import gzip
import json
import re
import shutil
from pathlib import Path

from relecture import REMINDERS_PER_PAGE, ROOT, QUIZ, load, reminder_items

OUT = ROOT / 'build' / 'relecture-agent'


def packs():
    manifest = load('dist/manifest.json')
    return {p['id']: json.loads(gzip.decompress(
        (QUIZ / 'dist' / p['fichier']).read_bytes()))
        for p in manifest['packs']}


def saheeh():
    """The English verses the app shows, from its `quran` package."""
    lock = (ROOT / 'pubspec.lock').read_text('utf-8')
    version = re.search(r'\n  quran:\n(?:    .*\n)*?    version: "(.+?)"', lock)[1]
    path = (Path.home() / '.pub-cache/hosted/pub.dev' / f'quran-{version}'
            / 'lib/translations/en_saheeh.dart')
    rows = re.findall(
        r'"surah_number":\s*(\d+),\s*"verse_number":\s*(\d+),\s*'
        r'"content":\s*("(?:[^"\\]|\\.)*")', path.read_text('utf-8'))
    verses = {f'{s}:{a}': json.loads(text.replace(r'\$', '$').replace(r"\'", "'"))
              for s, a, text in rows}
    assert len(verses) == 6236, len(verses)
    return verses


def pair(field, fr, en, **more):
    assert fr and en, field
    return {'champ': field, 'fr': fr, 'en': en, **more}


def question(q, verses):
    link = q['lien']
    refs = [f"{link['surah']}:{a}" for a in range(
        link['ayah'], (link.get('ayah_fin') or link['ayah']) + 1)]
    return {
        'id': q['id'],
        'textes': [
            pair('question', q['question']['fr'], q['question']['en']),
            *(pair(f'choix {n}', c['fr'], c['en'], juste=c['correct'])
              for n, c in enumerate(q['choix'], 1)),
            pair('explication', q['explication']['fr'], q['explication']['en']),
        ],
        'saheeh': {r: verses[r] for r in refs},
    }


def reminders():
    verses = load('textes/hamidullah-fr-quranai.json')['versets']
    rows = []
    for item in reminder_items():
        surah, span = item['ref'].split(':')
        first, last = int(span.split('-')[0]), int(span.split('-')[-1])
        rows.append({
            'id': item['id'], 'ref': item['ref'], 'genre': item['genre'],
            'titre': item['titre'], 'contexte': item['note'] or '',
            'fr': item['texte'], 'ar': item['ar'],
            'avant': {f'{surah}:{a}': verses[f'{surah}:{a}']
                      for a in range(first - 2, first)
                      if f'{surah}:{a}' in verses},
            'apres': {f'{surah}:{a}': verses[f'{surah}:{a}']
                      for a in range(last + 1, last + 3)
                      if f'{surah}:{a}' in verses},
        })
    return {f'rappels-{i // REMINDERS_PER_PAGE + 1}':
            rows[i:i + REMINDERS_PER_PAGE]
            for i in range(0, len(rows), REMINDERS_PER_PAGE)}


def english():
    pack, verses = packs(), saheeh()
    french, translated = pack['textes'], pack['textes']['traductions']['en']
    screens = [
        {'id': f'{section}.{key}', 'textes': [pair('texte', french[section][key], en)]}
        for section, keys in translated.items() for key, en in keys.items()]
    stories = [
        {'id': r['id'], 'textes': [pair('nom', r['personnage'], r['personnage_en'])]}
        for r in pack['recits']['recits']
    ] + [
        {'id': m['id'], 'textes': [
            pair('titre', m['titre'], m['titre_en']),
            pair('accroche', m['accroche'], m['accroche_en'])]}
        for m in pack['recits']['manches']
    ] + [question(q, verses) for q in pack['recits']['questions']]
    surahs = [question(q, verses) for q in pack['sourates']['questions']]
    half = (len(surahs) + 1) // 2
    notes = [
        {'id': e['id'], 'textes': [pair('note', e['note'], e['note_en'])],
         'saheeh': {f"{e['sourate']}:{a}": verses[f"{e['sourate']}:{a}"]
                    for a in range(e['debut'], e['fin'] + 1)}}
        for e in pack['devine']['extraits']]
    return {'ecrans': screens, 'recits': stories,
            'sourates-1': surahs[:half], 'sourates-2': surahs[half:],
            'devine': notes}


ABOUT = {
    'ecrans': 'les textes des écrans du quiz',
    'recits': 'les récits des prophètes : noms, manches et questions',
    'sourates-1': 'les questions sur les sourates, première moitié',
    'sourates-2': 'les questions sur les sourates, seconde moitié',
    'devine': 'les notes lues après une réponse de « Devine la sourate »',
}


def write(name, mission, files, extra=()):
    folder = OUT / name
    folder.mkdir(parents=True)
    ids = [row['id'] for rows in files.values() for row in rows]
    assert len(ids) == len(set(ids)), f'{name}: an id is there twice'
    for slug, rows in files.items():
        lines = ',\n'.join(json.dumps(r, ensure_ascii=False) for r in rows)
        (folder / f'{slug}.json').write_text(f'[\n{lines}\n]\n', 'utf-8')
    listing = '\n'.join(
        f'- `{slug}.json` : {len(rows)} éléments'
        + (f', {ABOUT[slug]}' if slug in ABOUT else '')
        for slug, rows in files.items())
    text = (QUIZ / 'relecture' / mission).read_text('utf-8')
    for key, value in {'%N%': str(len(ids)), '%FICHIERS%': listing,
                       '%PARTIES%': str(len(files))}.items():
        text = text.replace(key, value)
    (folder / 'MISSION.md').write_text(text, 'utf-8')
    for source, target in extra:
        shutil.copy(QUIZ / source, folder / target)
    shutil.make_archive(str(folder), 'zip', OUT, name)
    print(f'{len(ids):5d}  {folder}.zip')


def main():
    shutil.rmtree(OUT, ignore_errors=True)
    write('relecture-rappels', 'MISSION-RAPPELS.md', reminders())
    write('relecture-anglais', 'MISSION-ANGLAIS.md', english(), [
        ('textes/traductions/GLOSSAIRE-EN.md', 'GLOSSAIRE-EN.md'),
        ('textes/traductions/A-RELIRE-EN.md', 'CHOIX-DEJA-FAITS.md'),
    ])


if __name__ == '__main__':
    main()
