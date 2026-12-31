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

from relecture import FONT, ROOT, app_arabic, app_verses, french_spaces, load

FOLDER = ROOT / 'build/relecture-agent/relecture-rappels'
OUT = ROOT / 'build/relecture/decisions-rappels.html'

# The remarks on the translation that touch the meaning. Those about a misprint
# are gone: since 31/12/2026 the reminders show the translation of the reader.
TRANSLATION = {
    '20:15-16': '« Je la cache à peine » peut surprendre : l’Heure est inconnue des créatures.',
    '30:38-39': 'La traduction dit « à usure ». Ibn Kathir parle ici de cadeaux faits pour recevoir davantage, et non de l’usure interdite.',
    '51:47-49': 'La traduction ajoute « [constamment] ». L’explication d’Ibn Kathir consultée ne parle pas d’une extension continue.',
}

# Answered by « tel quel » or « sans phrase »: nothing in the content tells it.
ANSWERED = {('4:36-37', 'contexte'), ('67:12', 'titre')}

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
    current = {r['id']: r for r in load('rappels/rappels_v2.json')}
    for n in range(1, 6):
        reminders = json.loads((FOLDER / f'rappels-{n}.json').read_text('utf-8'))
        remarks = json.loads(
            (FOLDER / f'resultats-rappels-{n}.json').read_text('utf-8'))
        for reminder in reminders:
            now = current.get(reminder['id'])
            if now is None:  # taken out by a decision
                continue
            mine = [r for r in remarks if r['id'] == reminder['id']
                    and r['champ'] in ('titre', 'genre', 'contexte')
                    and (reminder['ref'], r['champ']) not in ANSWERED
                    and not (r['propose'] and r['propose'] == now.get(r['champ']))]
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
                'genre': reminder['genre'], 'titre': now['titre'],
                'ar': app_arabic(reminder['ref'], verses), 'fr': now['fr'],
                'liens': next((r['source'].split() for r in mine if r['source']), []),
                'decisions': decisions})
    assert seen == set(TRANSLATION), set(TRANSLATION) - seen
    return parts


def write_page(out, parts, title, intro, key, heading):
    text = french_spaces(json.dumps(parts, ensure_ascii=False,
                                    separators=(',', ':'))).replace('<', '\\u003c')
    page = Path(__file__).with_name('relecture_decisions.html').read_text('utf-8')
    font = base64.b64encode(FONT.read_bytes()).decode()
    for mark, value in (('%TITRE%', title), ('%INTRO%', intro), ('%CLE%', key),
                        ('%ENTETE%', heading), ('%POLICE%', font), ('%DONNEES%', text)):
        assert mark in page, mark
        page = page.replace(mark, value)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(page, 'utf-8')
    for part in parts:
        print(len(part['items']), 'cartes,',
              sum(len(i['decisions']) for i in part['items']), 'décisions :', part['nom'])
    print(out)


INTRO = """  <p>L’app montrera chaque jour un rappel&nbsp;: un titre et un verset. Une IA a relu les rappels et propose des changements. <strong>C’est vous qui décidez.</strong></p>
  <p>Touchez une réponse sous chaque proposition. Avec «&nbsp;Autre&nbsp;», vous écrivez ce que vous préférez, ou votre doute. Si un rappel ne doit pas être montré, écrivez-le aussi là.</p>"""


def main():
    data = [{'court': short, 'nom': name, 'aide': ask, 'items': part}
            for (short, name, ask), part in zip(PARTS, items()) if part]
    write_page(OUT, data, 'Rappels\u00a0: décisions à prendre', INTRO,
               'decisions-rappels-1', 'Décisions sur les rappels')


if __name__ == '__main__':
    main()
