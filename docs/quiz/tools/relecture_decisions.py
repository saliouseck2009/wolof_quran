#!/usr/bin/env python3
"""Builds the page where a person decides on the agent's remarks about the reminders.

    python3 docs/quiz/tools/relecture_decisions.py     -> build/relecture/decisions-rappels.html

It reads what the agent gave back in build/relecture-agent/relecture-rappels
(see dossier_agent.py) and keeps only what waits for a decision. The page works
alone, on a phone, without a connection. Nothing here changes the content: the
decisions come back as a plain text and are applied by hand.

The Arabic and the published translation are never up for correction: when a
misprint of the translation spoils the meaning, the choice is to show the
reminder or not.
"""
import base64
import json
from pathlib import Path

from relecture import FONT, ROOT, app_arabic, app_verses, french_spaces

FOLDER = ROOT / 'build/relecture-agent/relecture-rappels'
OUT = ROOT / 'build/relecture/decisions-rappels.html'

# The remarks on the translation that touch the meaning; the others are small
# misprints of the published edition, left as they are.
TRANSLATION = {
    '54:17': 'La traduction publiée écrit « médiation » là où l’on attend « méditation ».',
    '42:20': 'La traduction publiée écrit « la présence vie » là où l’on attend « la présente vie ».',
    '8:2-4': 'La traduction publiée écrit « dans le sentir d’Allah » là où l’on attend « dans le sentier d’Allah ».',
    '51:20-22': 'Il manque un mot dans la traduction publiée : « Et il y dans le ciel votre subsistance ».',
    '34:6': 'Il manque un mot dans la traduction publiée : « voient qu’on t’a fait descendre […] est la vérité ».',
    '34:1-2': 'La traduction publiée écrit « Il sait qui pénètre en terre et qui en sort » : on peut croire qu’il s’agit seulement de personnes.',
    '2:255': 'La traduction appelle le Kursî « Trône ». Ibn Kathir distingue le Kursî et le Trône.',
    '20:15-16': '« Je la cache à peine » peut surprendre : l’Heure est inconnue des créatures.',
    '22:78': 'Dans la traduction, c’est Abraham qui « vous a déjà nommés Musulmans ». Ibn Kathir retient que c’est Allah.',
    '30:38-39': 'La traduction dit « à usure ». Ibn Kathir parle ici de cadeaux faits pour recevoir davantage, et non de l’usure interdite.',
    '39:6': '« Huit couples de bestiaux » : Ibn Kathir compte deux ovins, deux caprins, deux camélidés et deux bovins, donc huit bêtes.',
    '51:47-49': 'La traduction ajoute « [constamment] ». L’explication d’Ibn Kathir consultée ne parle pas d’une extension continue.',
}

PARTS = [
    ('Délicats', 'Les cas délicats',
     'L’agent n’a pas su trancher. Votre avis compte le plus ici.'),
    ('Titres', 'Les titres',
     'Le titre proposé dit-il mieux ce que dit le verset ?'),
    ('Phrases', 'Les phrases d’explication',
     'Cette phrase serait affichée avec le verset, pour éviter un malentendu. Est-elle juste ?'),
    ('Traduction', 'La traduction',
     'La traduction publiée n’est jamais modifiée. Peut-on quand même montrer ce rappel ?'),
]


def decision(remark, reminder):
    field, proposal = remark['champ'], remark['propose']
    if field == 'contexte':
        name, now, keep = 'Phrase d’explication', '', 'Sans phrase'
    elif field == 'genre':
        name, now, keep = 'Genre', reminder['genre'], 'Garder l’actuel'
    else:
        name, now, keep = 'Titre', reminder['titre'], 'Garder l’actuel'
    choices = (['D’accord', keep] if proposal else
               ['Montrer tel quel', 'Ne pas montrer'])
    return {'champ': field, 'nom': name, 'actuel': now, 'propose': proposal,
            'raison': remark['raison'], 'choix': choices + ['Autre']}


def items():
    parts = [[] for _ in PARTS]
    seen = set()
    verses = app_verses()
    for n in range(1, 6):
        reminders = json.loads((FOLDER / f'rappels-{n}.json').read_text('utf-8'))
        remarks = json.loads(
            (FOLDER / f'resultats-rappels-{n}.json').read_text('utf-8'))
        for reminder in reminders:
            mine = [r for r in remarks if r['id'] == reminder['id']
                    and r['champ'] in ('titre', 'genre', 'contexte')]
            decisions = [decision(r, reminder) for r in mine]
            if reminder['ref'] in TRANSLATION:
                seen.add(reminder['ref'])
                decisions.append({
                    'champ': 'fr', 'nom': 'Traduction publiée', 'actuel': '',
                    'propose': '', 'raison': TRANSLATION[reminder['ref']],
                    'choix': ['On peut le montrer', 'Ne pas montrer', 'Autre']})
            if not decisions:
                continue
            fields = {r['champ'] for r in mine}
            part = (0 if any(r['avis'] == 'doute' for r in mine) else
                    1 if fields & {'titre', 'genre'} else
                    2 if fields else 3)
            parts[part].append({
                'id': reminder['id'], 'ref': reminder['ref'],
                'genre': reminder['genre'], 'titre': reminder['titre'],
                'ar': app_arabic(reminder['ref'], verses), 'fr': reminder['fr'],
                'liens': next((r['source'].split() for r in mine if r['source']), []),
                'decisions': decisions})
    assert seen == set(TRANSLATION), set(TRANSLATION) - seen
    return parts


def main():
    parts = items()
    data = [{'court': short, 'nom': name, 'aide': ask, 'items': part}
            for (short, name, ask), part in zip(PARTS, parts)]
    text = french_spaces(json.dumps(data, ensure_ascii=False,
                                    separators=(',', ':'))).replace('<', '\\u003c')
    page = Path(__file__).with_name('relecture_decisions.html').read_text('utf-8')
    font = base64.b64encode(FONT.read_bytes()).decode()
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text(page.replace('%POLICE%', font).replace('%DONNEES%', text), 'utf-8')
    for part in data:
        print(len(part['items']), 'rappels,',
              sum(len(i['decisions']) for i in part['items']), 'décisions :', part['nom'])
    print(OUT)


if __name__ == '__main__':
    main()
