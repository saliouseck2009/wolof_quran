#!/usr/bin/env python3
"""Builds the page where Saliou decides on the misprints of the French translation.

    python3 docs/quiz/tools/fautes_traduction.py     -> build/relecture/fautes-traduction.html

The quiz and the reminders use the Quran.ai copy of the Hamidullah translation;
the reader shows the edition of the package `quran` (Tanzil). The misprints, read
by comparing both, are in verification/fautes-traduction-hamidullah.tsv. In the
groups `sens` and `ortho` the right words are those of the other edition, and
this script checks it. In the group `part` they are only a proposal.

Nothing here changes a text: a sourced text is corrected on Saliou's word only.
"""
import csv
import gzip
import json
import re
from pathlib import Path
from urllib.parse import unquote, urlparse

from relecture import QUIZ, ROOT, french_spaces, load

LIST = QUIZ / 'verification/fautes-traduction-hamidullah.tsv'
OUT = ROOT / 'build/relecture/fautes-traduction.html'

PARTS = [
    ('sens', 'Le sens', 'Le sens change',
     'Avec la faute, la phrase dit autre chose. Le bon texte est celui de l’autre édition.'),
    ('ortho', 'Orthographe', 'Fautes d’orthographe et mots oubliés',
     'Le bon texte est celui de l’autre édition. Regardez la liste, touchez « Laisser » là où vous n’êtes pas d’accord, puis acceptez le reste en une fois.'),
    ('part', 'À part', 'Pas de modèle exact',
     'Ici l’autre édition n’écrit pas la phrase de la même façon, ou elle a la même faute. La correction est une proposition de Claude : elle ne vient d’aucune édition.'),
]


def package_french():
    config = json.loads((ROOT / '.dart_tool/package_config.json').read_text('utf-8'))
    root = next(p['rootUri'] for p in config['packages'] if p['name'] == 'quran')
    text = (Path(unquote(urlparse(root).path)) / 'lib/translations/fr_hamidullah.dart').read_text('utf-8')
    quoted = r'"(?:\\.|[^"\\])*"|\'(?:\\.|[^\'\\])*\''
    verses = {}
    for surah, ayah, content in re.findall(
            r'"surah_number":\s*(\d+),\s*"verse_number":\s*(\d+),\s*"content":\s*((?:(?:'
            + quoted + r')\s*)+)', text):
        joined = ''.join(part[1:-1] for part in re.findall(quoted, content))
        verses[f'{surah}:{ayah}'] = re.sub(r'\\(.)', r'\1', joined).replace("'", '’')
    assert len(verses) == 6236, len(verses)
    return verses


def pack(name):
    path, = (QUIZ / 'dist/packs').glob(f'{name}-*.json.gz')
    return json.loads(gzip.decompress(path.read_bytes()))


def around(text, start, end, room=70):
    """The words before, the words to look at, the words after."""
    left, right = max(0, start - room), min(len(text), end + room)
    left = text.rfind(' ', 0, left) + 1 if left else 0
    right = (text.find(' ', right) + 1 or len(text)) if right < len(text) else right
    return [('… ' if left else '') + text[left:start], text[start:end],
            text[end:right].rstrip() + (' …' if right < len(text) else '')]


def items():
    copy = load('textes/hamidullah-fr-quranai.json')['versets']
    other = package_french()
    path_texts, stories = pack('epreuve')['textes_fr'], pack('recits')['textes_fr']
    reminders = {}
    for reminder in pack('rappels')['rappels']:
        for ayah in range(reminder['verset_debut'], reminder['verset_fin'] + 1):
            reminders.setdefault(f"{reminder['sourate']}:{ayah}", []).append(reminder['fr'])
    parts = {part[0]: [] for part in PARTS}
    for row in csv.DictReader(LIST.open(encoding='utf-8'), delimiter='\t'):
        ref, wrong, right = row['verset'], row['ecrit'], row['propose']
        text = copy[ref]
        assert text.count(wrong) == 1, (ref, wrong, text.count(wrong))
        start = text.index(wrong)
        item = {
            'id': f'{ref}/{wrong[:40]}', 'ref': ref, 'ecrit': wrong, 'bon': right,
            'note': row['note'], 'avant': around(text, start, start + len(wrong)),
            'copie': text, 'autre': other[ref],
            'ou': [name for name, there in (
                ('Quiz', wrong in path_texts.get(ref, '') or wrong in stories.get(ref, '')),
                ('Rappels', any(wrong in fr for fr in reminders.get(ref, []))),
            ) if there],
        }
        fixed = text[:start] + right + text[start + len(wrong):]
        if row['partie'] == 'part':
            item['apres'] = around(fixed, start, start + len(right))
        else:
            at = other[ref].lower().find(right.lower().replace("'", '’'))
            assert at >= 0, (ref, right, other[ref])
            item['apres'] = around(other[ref], at, at + len(right))
        parts[row['partie']].append(item)
    return parts


def main():
    parts = items()
    data = [{'cle': key, 'court': short, 'nom': french_spaces(name),
             'aide': french_spaces(ask), 'items': parts[key]}
            for key, short, name, ask in PARTS]
    text = json.dumps(data, ensure_ascii=False, separators=(',', ':')).replace('<', '\\u003c')
    page = Path(__file__).with_name('fautes_traduction.html').read_text('utf-8')
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(page.replace('%DONNEES%', text), 'utf-8')
    for part in data:
        shown = part['items']
        print(len(shown), part['nom'], '| quiz', sum('Quiz' in i['ou'] for i in shown),
              '| rappels', sum('Rappels' in i['ou'] for i in shown),
              '| nulle part', sum(not i['ou'] for i in shown))
    print(OUT)


if __name__ == '__main__':
    main()
