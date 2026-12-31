#!/usr/bin/env python3
"""Builds the page for the 40 remarks the second agent left to a person.

    python3 docs/quiz/tools/verification_decisions.py
        -> build/verification-islamique/decisions.html

It reads build/verification-islamique (see dossier_decisions.py). Nothing here
changes the content, and the Arabic and the published translation are never up
for correction: the only choice on them is to show the card or not.
"""
import json
import re

from relecture import ROOT, app_arabic, app_verses, load
from relecture_decisions import write_page

FOLDER = ROOT / 'build/verification-islamique'
OUT = FOLDER / 'decisions.html'

# The names of the cards, so that a sentence does not say « Noé » under « Nuh ».
NAMES = {'Moïse': 'Musa', 'Noé': 'Nuh', 'Abraham': 'Ibrahim', 'Ismaël': 'Ismaïl',
         'Joseph': 'Youssouf', 'Jésus': '‘Isa', 'Zacharie': 'Zakariya',
         'Chouayb': 'Shu‘ayb', 'Lot': 'Lut', 'Salomon': 'Sulayman', 'Jonas': 'Yunus'}

# Sentences naming each scholar, written from the passages opened on 31/12/2026
# (As-Sa'di, Ibn Kathir in Arabic, Al-Qurtubi).
MECCA = ('Selon Ibn Kathir, l’avis le plus connu est : sortir de La Mecque et entrer à Médine. '
         'Selon As-Sa’di : que toute entrée et toute sortie se fassent dans l’obéissance à Allah.')
BOTH = {
    'r-074-054': 'Selon Ibn Kathir, ce rappel est le Coran. Selon As-Sa’di, c’est cette sourate ou l’avertissement qu’elle contient.',
    'r-003-200': 'Ibn Kathir rapporte ici la constance dans l’adoration et la garde face à l’ennemi. As-Sa’di parle de la garde des lieux menacés.',
    'r-004-148': 'Selon Ibn Kathir et As-Sa’di, la personne lésée peut dénoncer le tort subi, sans mentir ni dépasser la mesure. Patienter ou pardonner reste meilleur.',
    'r-015-085': 'Selon Ibn Kathir, cet ordre date d’avant le combat. Selon As-Sa’di, c’est un pardon sans rancune, sauf là où une sanction s’impose.',
    'r-017-080': MECCA,
    'r-017-110': 'Ibn Kathir et As-Sa’di parlent de la récitation : assez haute pour ceux qui écoutent, sans provoquer les insultes des polythéistes. Ibn Kathir cite aussi d’autres avis.',
    'r-021-087': 'Selon Ibn Kathir et As-Sa’di, Yunus était parti irrité contre son peuple. Il invoque Allah depuis le ventre du poisson.',
    'r-034-006': 'Selon Ibn Kathir, ils verront cette vérité de leurs yeux au Jour dernier. Selon As-Sa’di, les gens de savoir en ont déjà la certitude.',
    'r-047-033': 'Selon Ibn Kathir, c’est l’abandon de la foi qui annule les œuvres. As-Sa’di cite aussi la vantardise, l’ostentation et le fait d’interrompre une œuvre.',
    'r-050-016': 'Selon Ibn Kathir, ce sont les anges d’Allah qui sont si proches. Al-Qurtubi rapporte une proximité de savoir et de pouvoir, et non de distance.',
    'r-073-019': 'Selon Ibn Kathir, « ceci » désigne cette sourate. Selon As-Sa’di, c’est l’avertissement sur le Jour de la Résurrection.',
    'r-093-006': 'Selon Ibn Kathir et As-Sa’di, « égaré » veut dire qu’avant la révélation, le Prophète ne connaissait ni le Livre ni la foi. Ibn Kathir cite aussi d’autres avis.',
    'r-095-004': 'Selon Ibn Kathir et As-Sa’di, « le niveau le plus bas » est le Feu. Al-Qurtubi rapporte aussi un autre avis : la grande vieillesse.',
    'd-017-080': MECCA,
}

TRANSLATION = {
    'r-020-015': '« Je la cache à peine » peut faire croire que l’Heure est presque connue. As-Sa’di dit qu’elle est cachée à toutes les créatures.',
    'r-030-038': 'Le texte dit « à usure ». Ibn Kathir et As-Sa’di parlent ici de cadeaux faits pour recevoir davantage.',
    'r-051-047': 'La traduction ajoute « [constamment] ». Aucun des trois commentaires lus ne parle d’une extension continue.',
}

# Why a supplication should be shown (True) or not. The test is the wording
# itself: does it speak of the life of one person?
USE = {
    'd-002-250': (True, 'Une demande d’endurance et de victoire. La phrase dit bien qu’il s’agit d’une bataille.'),
    'd-003-053': (True, 'Une déclaration de foi. La phrase dit qui la prononce.'),
    'd-003-147': (True, 'Une demande de pardon et de fermeté. La phrase dit bien qu’il s’agit d’un combat.'),
    'd-004-075': (False, 'Elle parle de « cette cité » : la ville où ces personnes étaient opprimées.'),
    'd-007-047': (True, 'Les mots sont généraux. La phrase déjà dans l’app dit qui parle.'),
    'd-007-089': (False, 'Elle parle du conflit entre Shu‘ayb et son peuple.'),
    'd-012-033': (False, 'Elle parle de la prison et des femmes de l’histoire de Youssouf.'),
    'd-012-101': (False, 'Elle parle du pouvoir et des rêves donnés à Youssouf.'),
    'd-014-035': (False, 'Ibrahim y parle de sa cité et de ceux qui le suivent.'),
    'd-014-040': (True, 'Une demande pour la prière, les enfants et les croyants. La phrase explique le cas du père d’Ibrahim.'),
    'd-017-024': (True, 'As-Sa’di explique ce verset ainsi : invoque pour tes parents, vivants ou morts. Ibn Kathir ajoute une réserve pour des parents associateurs.'),
    'd-019-004': (False, 'Zakariya y parle de sa vieillesse et de son épouse.'),
    'd-021-112': (True, 'Les mots sont généraux. La phrase dit la situation du Prophète.'),
    'd-023-026': (False, 'Nuh y parle de son peuple qui le traite de menteur.'),
    'd-026-117': (False, 'Nuh y parle de son peuple et des croyants avec lui.'),
    'd-026-169': (False, '« Ce qu’ils font » désigne les actes du peuple de Lut.'),
    'd-027-044': (False, 'La reine de Saba y parle d’elle-même et de Sulayman.'),
    'd-038-041': (False, 'Ayyub y raconte son épreuve. Ce n’est pas une demande.'),
    'd-044-020': (False, 'Musa y parle à ceux qui veulent le lapider.'),
    'd-054-010': (False, 'Nuh y demande de l’aide contre son peuple.'),
    'd-066-008': (True, 'Une demande de lumière et de pardon. La phrase dit qu’elle est prononcée au Jour dernier.'),
    'd-066-011': (False, 'La femme de Pharaon y demande d’être sauvée de Pharaon.'),
    'd-071-028': (False, 'Nuh y demande aussi la perte des injustes. Les savants n’ont pas le même avis sur qui est visé.'),
}

INTRO = """  <p>Un agent a relu les rappels et les invocations avec des livres de savants. Il reste 40 points qu’il n’a pas voulu trancher. <strong>C’est vous qui décidez.</strong></p>
  <p>Mon conseil est écrit sous chaque point. Ce n’est pas un avis religieux&nbsp;: en cas de doute, demandez à une personne de savoir, ou choisissez de ne pas montrer.</p>
  <p>Le Coran et sa traduction ne sont jamais modifiés.</p>
"""


def app_names(text):
    text = re.sub(r'\b(' + '|'.join(NAMES) + r')\b', lambda m: NAMES[m[1]], text)
    return text.replace("'", '’')


def main():
    results = [json.loads((FOLDER / f'resultats-{n}.json').read_text('utf-8'))
               for n in ('rappels', 'invocations')]
    pending = [r for rows in results for r in rows if r['decision'] == 'a_decider']
    sentences = {r['id']: app_names(r['texte']) for r in results[1]
                 if r['decision'] == 'changer' and r['champ'] == 'contexte'}
    first = {r['id']: p['propose'] for r in json.loads(
        (FOLDER / 'rappels.json').read_text('utf-8')) for p in r['points']
        if p['champ'] == 'contexte'}
    cards = {c['id']: c for c in load('rappels/rappels_v2.json') + load('rappels/duaas_v2.json')}
    verses = app_verses()
    parts = {'fr': [], 'contexte': [], 'invocation': []}
    for row in pending:
        key, field = row['id'], row['champ']
        card = cards[key]
        a, b = card['verset_debut'], card['verset_fin']
        ref = f"{card['sourate']}:{a}" + (f'-{b}' if b != a else '')
        d = {'champ': field, 'actuel': '', 'propose': ''}
        if field == 'fr':
            d |= {'nom': 'Traduction publiée', 'raison': TRANSLATION[key],
                  'conseil': 'ne pas montrer. Il reste beaucoup d’autres rappels, et le verset reste dans le lecteur.',
                  'choix': ['Montrer', 'Ne pas montrer', 'Autre']}
        elif field == 'contexte':
            now = card['contexte']
            other = 'Phrase actuelle' if now else 'Un seul avis'
            shared = BOTH[key].startswith('Selon Ibn Kathir et As-Sa’di')
            new = 'Phrase commune' if shared else 'Chaque avis'
            d |= {'nom': 'Phrase d’explication',
                  'propositions': [[new, BOTH[key]], [other, app_names(now or first[key])]],
                  'raison': ('la phrase d’avant donne un seul avis ou trop de détails.' if shared
                             else 'les savants n’expliquent pas ce passage de la même façon.'),
                  'conseil': f'« {new} ».',
                  'choix': [new, other, 'Sans phrase', 'Autre']}
        else:
            show, why = USE[key]
            sentence = sentences.get(key) or card['contexte']
            d |= {'nom': 'Montrer cette invocation ?', 'raison': why,
                  'propositions': [['Phrase affichée avec elle', sentence]] if sentence else [],
                  'conseil': 'montrer.' if show else 'ne pas montrer.',
                  'choix': ['Montrer', 'Ne pas montrer', 'Autre']}
        links = list(dict.fromkeys(re.findall(r'https://quran\.com/[\d:]+/tafsirs/\d+', row['source'])))
        if key.endswith('-017-080'):
            links.append('https://quran.com/17:80/tafsirs/14')
        parts[field].append({
            'id': key, 'ref': ref, 'titre': card['titre'],
            'genre': card.get('qui') or 'rappel',
            'ar': card.get('ar_invocation') or app_arabic(ref, verses),
            'fr': card.get('fr_invocation') or card['fr'],
            'liens': links, 'decisions': [d]})
    assert [len(p) for p in parts.values()] == [3, 14, 23]
    names = {
        'fr': ('Traductions', 'La traduction peut être mal comprise',
               'La traduction publiée ne change pas. Peut-on montrer ce rappel ?'),
        'contexte': ('Explications', 'Les savants diffèrent',
                     'Quelle phrase afficher avec le verset ? Les phrases qui citent les savants sont un résumé, pas leurs mots exacts.'),
        'invocation': ('Invocations', 'Les invocations liées à une histoire',
                       'La page s’appelle « Invocations du Coran ». Faut-il y montrer celle-ci ?'),
    }
    data = [{'court': names[f][0], 'nom': names[f][1], 'aide': names[f][2], 'items': p}
            for f, p in parts.items()]
    write_page(OUT, data, '40 décisions à prendre', INTRO,
               'decisions-verification-1', 'Décisions après la vérification')


if __name__ == '__main__':
    main()
