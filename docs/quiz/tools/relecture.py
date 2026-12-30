#!/usr/bin/env python3
"""Builds the proofreading pages of the quiz content, one HTML file each.

    python3 docs/quiz/tools/relecture.py [folder]     (default: build/relecture)

Each page works alone, on a phone or a computer, without a connection. The
person marks every item, then sends the remarks as a plain text. Nothing here
changes the content: the corrections are made by hand, from that text.
"""
import base64
import html
import json
import re
import sys
from pathlib import Path
from urllib.parse import unquote, urlparse

ROOT = Path(__file__).resolve().parents[3]
QUIZ = ROOT / 'docs' / 'quiz'
FONT = ROOT / 'fonts' / 'KfgqpcHafsUthmanicScriptRegular-1jGEe.ttf'
REMINDERS_PER_PAGE = 100


def load(path):
    return json.loads((QUIZ / path).read_text(encoding='utf-8'))


def surah_items():
    """The 63 meanings, then the general questions the app really asks: the
    same choice as in surah_facts_repository_impl.dart."""
    rows = load('verification/questions-theme1-sourates_v2.json') + load(
        'verification/questions-sourates-sens-numeros_v2.json')
    meanings, general, asked = [], [], set()
    for row in rows:
        question = row['question']['fr']
        fact = row['fait_id']
        if re.match(r'(sens|num)-\d+$', fact):
            asked.add(question.strip().lower())
        if row['variante'] != 1 or row.get('retire'):
            continue
        right = next(c['fr'] for c in row['choix'] if c['correct'])
        wrong = [c['fr'] for c in row['choix'] if not c['correct']]
        item = {
            'id': row['id'], 'titre': question, 'reponse': right,
            'autres': wrong, 'texte': row['explication']['fr'],
            'ref': f"{row['lien']['surah']}:{row['lien']['ayah']}",
        }
        if re.match(r'sens-\d+$', fact):
            meanings.append(item)
        elif not fact.endswith('-sens') and not fact.startswith('num-'):
            general.append(item)
    general = [i for i in general if i['titre'].strip().lower() not in asked]
    return sorted(meanings, key=lambda i: i['id']) + general


def reminder_items():
    names = {'rappel': 'Rappel', 'conseil': 'Conseil',
             'espérance': 'Espérance', 'mise_en_garde': 'Mise en garde',
             'invocation': 'Invocation'}
    items = []
    for row in load('rappels/rappels_v2.json'):
        if row['verifie']:
            continue
        first, last = row['verset_debut'], row['verset_fin']
        verses = str(first) if first == last else f'{first}-{last}'
        items.append({
            'id': row['id'], 'titre': row['titre'], 'ar': row['ar'],
            'texte': row['fr'], 'note': row['contexte'],
            'ref': f"{row['sourate']}:{verses}",
            'genre': names.get(row['type'], row['type']),
        })
    return items


def word_items():
    verses = load('textes/hamidullah-fr-quranai.json')['versets']
    return [{
        'id': w['id'], 'mot': w['mot'], 'titre': w['sens'],
        'ar': w['forme'], 'texte': verses[w['verset']],
        'note': w['remarque'], 'ref': w['verset'],
        'genre': f"{w['fois']} fois dans le Coran",
    } for w in load('relecture/mots-al-fatiha.json')['mots']]


def app_verses():
    """The Quran text of the app (package `quran`). The Hafs font is made for
    it: with the text of the reminders it draws a big black dot for the sign
    of a silent letter (U+06DF)."""
    config = json.loads((ROOT / '.dart_tool/package_config.json').read_text('utf-8'))
    root = next(p['rootUri'] for p in config['packages'] if p['name'] == 'quran')
    text = (Path(unquote(urlparse(root).path)) / 'lib/quran_text.dart').read_text('utf-8')
    verses = {(int(s), int(v)): c for s, v, c in re.findall(
        r'"surah_number":\s*(\d+),\s*"verse_number":\s*(\d+),\s*"content":\s*"([^"]*)"',
        text)}
    assert len(verses) == 6236, len(verses)
    return verses


def app_arabic(ref, verses):
    """The whole verses of `4:36-37`, each one with its number."""
    surah, ayahs = ref.split(':')
    first, _, last = ayahs.partition('-')
    return ' '.join(
        f"{verses[int(surah), n].strip()} \ufd3f"
        f"{str(n).translate(str.maketrans('0123456789', '٠١٢٣٤٥٦٧٨٩'))}\ufd3e"
        for n in range(int(first), int(last or first) + 1))


def pages():
    yield 'noms-des-sourates', 'Sens des noms de sourates', [
        'La bonne réponse est-elle juste ?',
        'Les autres réponses sont-elles vraiment fausses ?',
    ], surah_items()
    verses = app_verses()
    items = [{**i, 'ar': app_arabic(i['ref'], verses)} for i in reminder_items()]
    parts = [items[i:i + REMINDERS_PER_PAGE]
             for i in range(0, len(items), REMINDERS_PER_PAGE)]
    for n, part in enumerate(parts, 1):
        yield f'rappels-{n}', f'Rappels, partie {n} sur {len(parts)}', [
            'Le titre dit-il fidèlement ce que dit le verset ?',
            "Lu seul, sans les versets d'avant et d'après, "
            'le verset peut-il être mal compris ?',
        ], part
    yield 'mots-al-fatiha', "Les mots d'Al-Fatiha (brouillon)", [
        'Le sens est-il juste, dans un français simple ?',
        'Faut-il un deuxième sens ? Un mot « pas sûr » ne sera pas publié.',
    ], word_items()


def french_spaces(text):
    """No line break before « ? » or inside « … »."""
    return re.sub(r'(?<=«) | (?=[?!:;»])', '\u00a0', text)


def render(slug, title, asks, items, font):
    data = french_spaces(json.dumps(
        {'slug': slug, 'titre': title, 'items': items}, ensure_ascii=False,
        separators=(',', ':'),
    )).replace('<', '\\u003c')
    template = Path(__file__).with_name('relecture.html').read_text('utf-8')
    for key, value in {
        '%TITRE%': html.escape(title),
        '%QUESTIONS%': ''.join(
            f'<li>{html.escape(french_spaces(a))}</li>' for a in asks),
        '%POLICE%': font,
        '%DONNEES%': data,
    }.items():
        template = template.replace(key, value)
    return template


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / 'build/relecture'
    out.mkdir(parents=True, exist_ok=True)
    font = base64.b64encode(FONT.read_bytes()).decode()
    for slug, title, asks, items in pages():
        ids = [i['id'] for i in items]
        assert len(ids) == len(set(ids)), f'{slug}: an id is there twice'
        path = out / f'{slug}.html'
        path.write_text(render(slug, title, asks, items, font), 'utf-8')
        print(f'{len(items):4d}  {path}')


if __name__ == '__main__':
    main()
