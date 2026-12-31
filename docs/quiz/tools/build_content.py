#!/usr/bin/env python3
"""Construit les packs de contenu du quiz Coran Wolof et le manifeste.

Usage : python3 docs/quiz/tools/build_content.py   (depuis n'importe où)
Sortie : docs/quiz/dist/manifest.json + docs/quiz/dist/packs/<pack>-<hash>.json.gz
Puis : mettre en ligne le dossier dist/ (le manifeste en dernier). L'app le lit au lancement.

Traductions : <contenu>/traductions/<pack>_en.json, fusionnées dans le même pack. Une langue n'est
ouverte que par `langues` de config/regles.json ; tout y est alors exigé (rien ne manque, et le
français n'a pas changé depuis la traduction). Après avoir relu les traductions signalées :
    python3 docs/quiz/tools/build_content.py --traductions-a-jour
"""
import json, glob, gzip, hashlib, os, re, sys, unicodedata, datetime
Q = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
def L(p): return json.load(open(os.path.join(Q, p), encoding='utf-8'))
errs, warns = [], []
def err(m): errs.append(m)
def warn(m): warns.append(m)
def norm(s): return ''.join(c for c in unicodedata.normalize('NFD', s.lower()) if unicodedata.category(c) != 'Mn').replace('‘','').replace("'",'').replace(' ','-')

index = L('devine/index-versets.json')
REFS = {v['ref'] for v in index}
NV = {}
for v in index: NV[v['sourate']] = max(NV.get(v['sourate'], 0), v['verset'])
def chk_ref(r, ctx):
    if r not in REFS: err(f'{ctx} : référence inconnue {r}')

DROP = {'sources', 'explication_sources', 'accroche_statut', 'statut', 'verif_ia', 'question_v4', 'choix_v4', 'reformulation', 'relecture', 'revue_finale', 'retrait'}
def clean(o): return {k: v for k, v in o.items() if k not in DROP}
def chk_q(q, ctx):
    ch = q.get('choix', [])
    if len(ch) != 3: err(f'{ctx} {q.get("id")} : {len(ch)} choix au lieu de 3')
    if sum(1 for c in ch if c.get('correct')) != 1: err(f'{ctx} {q.get("id")} : il faut exactement 1 bonne réponse')

ids = {}
def reg(i, ctx):
    if i in ids: err(f'identifiant en double : {i} ({ctx} et {ids[i]})')
    ids[i] = ctx

# --- récits
recits = [clean(q) for q in L('variantes/questions-personnages_v6.json')]
for q in recits:
    reg(q['id'], 'recits'); chk_q(q, 'recits')
    l = q.get('lien') or {}
    if l.get('surah') and l.get('ayah'):
        chk_ref(f"{l['surah']}:{l['ayah']}", q['id'])
        if l.get('ayah_fin'): chk_ref(f"{l['surah']}:{l['ayah_fin']}", q['id'] + ' (fin)')
    vi = q.get('verset_indice')  # absent ou null = pas de coup de pouce « Voir le verset »
    if vi: chk_ref(f"{vi['surah']}:{vi['ayah']}", q['id'] + ' (indice)')
manches = []
for m in L('verification/manches_v2.json'):
    m = clean(m); m['id'] = f"m-{norm(m['personnage'])}-{m['manche']}"; reg(m['id'], 'manches'); manches.append(m)
# --- liste des récits : ordre, nom arabe (config/recits.json) ; manches, questions et sourates calculées
liste_recits = []
cfg_recits = L('config/recits.json')['recits']
persos_q = {q['personnage'] for q in recits}
for i, r in enumerate(cfg_recits, 1):
    p = r['personnage']; rid = norm(p)
    ms = sorted((m for m in manches if m['personnage'] == p), key=lambda m: m['manche'])
    v1 = [q for q in recits if q['personnage'] == p and q.get('variante') == 1]
    if not ms or not v1: err(f'config/recits.json : récit sans manche ou sans question : {p}')
    if [m['manche'] for m in ms] != list(range(1, len(ms) + 1)): err(f'{p} : manches non numérotées de 1 à {len(ms)}')
    sour_r = sorted({(q.get('lien') or {}).get('surah') for q in v1} - {None})
    liste_recits.append({'id': rid, 'ordre': i, 'personnage': p, 'nom_ar': r['nom_ar'], 'manches': [m['id'] for m in ms],
                         'nb_manches': len(ms), 'nb_questions': len(v1), 'etoiles_max': 3 * len(ms), 'sourates': sour_r})
for p in persos_q - {r['personnage'] for r in cfg_recits}: err(f'config/recits.json : récit manquant : {p}')
# --- sourates (savoirs)
sour = [clean(q) for q in L('verification/questions-theme1-sourates_v2.json') + L('verification/questions-sourates-sens-numeros_v2.json')]
for q in sour: reg(q['id'], 'sourates'); chk_q(q, 'sourates')
# --- épreuve : références seulement (les textes viennent de la base de l'app)
epr = []
for f in sorted(glob.glob(os.path.join(Q, '*/epreuve_s*.json'))):
    for q in json.load(open(f, encoding='utf-8')):
        reg(q['id'], 'epreuve'); chk_q(q, 'epreuve')
        for c in q['choix']: chk_ref(c['ref'], q['id'])
        epr.append({'id': q['id'], 's': q['sourate'], 'v': q['verset'], 'f': q['format'], 'p': q.get('partie'),
                    'c': [c['ref'] for c in q['choix']], 'ok': [i for i, c in enumerate(q['choix']) if c['correct']][0]})
# --- devine : identifiant stable par sourate et niveau
dev = []
for e in L('devine/devine-extraits.json'):
    i = f"dv-{e['sourate']}-{e['niveau']}"; reg(i, 'devine')
    for a in range(e['verset_debut'], e['verset_fin'] + 1): chk_ref(f"{e['sourate']}:{a}", i)
    dev.append({'id': i, 'sourate': e['sourate'], 'niveau': e['niveau'], 'debut': e['verset_debut'], 'fin': e['verset_fin'], 'note': e.get('note')})
# --- rappels et invocations
rap = [clean(r) for r in L('rappels/rappels_v2.json')]
dua = [clean(d) for d in L('rappels/duaas_v2.json')]
for r in rap + dua:
    reg(r['id'], 'rappels')
    for a in range(r['verset_debut'], r['verset_fin'] + 1): chk_ref(f"{r['sourate']}:{a}", r['id'])
# Traductions (R9) : rappels/traductions/<pack>_<langue>.json, fusionnées en <champ>_<langue>
# (titre_en, qui_ar, invocation_en…). Le français reste la source. Une langue ne
# s'affiche que si elle figure dans regles.jeux.rappels.langues, après relecture.
for nom, cartes in (('rappels', rap), ('invocations', dua)):
    for lang in ('en', 'ar'):
        chemin = f'rappels/traductions/{nom}_{lang}.json'
        if not os.path.exists(os.path.join(Q, chemin)): warn(f'{chemin} absent'); continue
        trad = L(chemin)[nom]
        connus = {c['id'] for c in cartes}
        for i in set(trad) - connus: err(f'{chemin} : identifiant inconnu {i}')
        for c in cartes:
            t = trad.get(c['id'])
            if not t: warn(f'{chemin} : {c["id"]} non traduit'); continue
            for champ, valeur in t.items():
                if not isinstance(valeur, str) or not valeur.strip(): err(f'{chemin} {c["id"]} : {champ} vide')
                c[f'{champ}_{lang}'] = valeur
# --- anglais du quiz : textes des écrans, récits, questions sur les sourates, notes de Devine.
# L'empreinte du français traduit est gardée (textes/traductions/sources_<langue>.json) : si le français
# change ensuite, la traduction est signalée au lieu de rester fausse en silence.
REGLES = L('config/regles.json')
TEXTES = L('textes/textes-quiz.json')
LANGUES = REGLES.get('langues', ['fr'])
A_JOUR = '--traductions-a-jour' in sys.argv
def variables(t): return sorted(re.findall(r'\{\w+\}', t))
def traduire(lang):
    dire = err if lang in LANGUES else warn
    p_src = os.path.join(Q, f'textes/traductions/sources_{lang}.json')
    connues = json.load(open(p_src, encoding='utf-8')) if os.path.exists(p_src) else {}
    sources, manque, change = {}, [], []
    def lire(chemin):
        if os.path.exists(os.path.join(Q, chemin)): return L(chemin)
        dire(f'{chemin} absent'); return {}
    def prend(cle, francais, traduit):
        """La traduction de `francais`, contrôlée ; None s'il n'y en a pas."""
        if not isinstance(traduit, str) or not traduit.strip(): manque.append(cle); return None
        if variables(francais) != variables(traduit): err(f'{lang} {cle} : variables {variables(francais)} / {variables(traduit)}')
        h = hashlib.sha256(francais.encode('utf-8')).hexdigest()[:8]; sources[cle] = h
        if not A_JOUR and connues.get(cle, h) != h: change.append(cle)
        return traduit
    def inconnus(chemin, donnes, attendus):
        for i in set(donnes) - set(attendus): err(f'{chemin} : identifiant inconnu {i}')
    def questions(chemin, trad, lignes):
        inconnus(chemin, trad, [q['id'] for q in lignes])
        for q in lignes:
            i = q['id']; t = trad.get(i, {})
            for champ in ('question', 'explication'):
                v = prend(f'{i}.{champ}', q[champ]['fr'], t.get(champ))
                if v: q[champ][lang] = v
            choix = t.get('choix') or [None] * 3
            if len(choix) != len(q['choix']): err(f'{chemin} {i} : {len(choix)} choix'); continue
            for n, (c, v) in enumerate(zip(q['choix'], choix)):
                v = prend(f'{i}.choix{n}', c['fr'], v)
                if v: c[lang] = v
            if None not in choix and len({c.strip().lower() for c in choix}) != len(choix): err(f'{chemin} {i} : deux choix identiques')
    # Écrans
    chemin = f'textes/traductions/textes_{lang}.json'
    trad = lire(chemin).get('textes', {}); sections = {}
    for s, cles in TEXTES.items():
        if not isinstance(cles, dict): continue
        inconnus(f'{chemin} {s}', trad.get(s, {}), cles)
        sections[s] = {k: v for k, fr in cles.items() if k != '_info' for v in [prend(f'{s}.{k}', fr, trad.get(s, {}).get(k))] if v}
    if any(sections.values()): TEXTES.setdefault('traductions', {})[lang] = sections
    # Récits
    chemin = f'variantes/traductions/recits_{lang}.json'
    trad = lire(chemin); noms = trad.get('personnages', {}); tm = trad.get('manches', {})
    inconnus(chemin, noms, [r['personnage'] for r in liste_recits]); inconnus(chemin, tm, [m['id'] for m in manches])
    for r in liste_recits:
        v = prend(f"personnage.{r['id']}", r['personnage'], noms.get(r['personnage']))
        if v: r[f'personnage_{lang}'] = v
    for m in manches:
        for champ in ('titre', 'accroche'):
            v = prend(f"{m['id']}.{champ}", m[champ], tm.get(m['id'], {}).get(champ))
            if v: m[f'{champ}_{lang}'] = v
    questions(chemin, trad.get('questions', {}), recits)
    # Sourates
    chemin = f'verification/traductions/sourates_{lang}.json'
    questions(chemin, lire(chemin).get('questions', {}), sour)
    # Devine : la note lue sous le résultat
    chemin = f'devine/traductions/devine_{lang}.json'
    notes = lire(chemin).get('notes', {}); inconnus(chemin, notes, [e['id'] for e in dev])
    for e in dev:
        v = prend(f"{e['id']}.note", e['note'], notes.get(e['id']))
        if v: e[f'note_{lang}'] = v
    if manque: dire(f'{lang} : {len(manque)} texte(s) non traduit(s) : ' + ', '.join(manque[:8]))
    if change: dire(f'{lang} : le français a changé, à relire : ' + ', '.join(change[:20]))
    if A_JOUR: json.dump(sources, open(p_src, 'w', encoding='utf-8'), ensure_ascii=False, indent=0, sort_keys=True)
for lang in LANGUES:
    if lang not in ('fr', 'en'): err(f'config/regles.json : langue sans traduction : {lang}')
traduire('en')
# --- cohérence manches / questions
cnt = {}
for q in recits:
    if q.get('variante') == 1: k = ('-'.join(q['id'].split('-')[:-2]), q.get('manche')); cnt[k] = cnt.get(k, 0) + 1
for m in manches:
    k = (m['id'][2:].rsplit('-', 1)[0], m['manche'])
    n = cnt.get(k)
    if n is not None and n != m.get('nb_questions'): warn(f"{m['id']} : nb_questions={m.get('nb_questions')} mais {n} questions v1")
# --- retraits
ret = L('config/retraits.json').get('ids', [])
for i in ret:
    if i not in ids: warn(f'retrait inconnu : {i}')

# --- traduction française affichée par le quiz : celle de la lecture du Coran dans l'app (package quran,
#     décision de Saliou du 31/12/2026), copiée par tools/traduction_app.py. L'arabe vient aussi du package.
HFR = L('textes/hamidullah-fr-app.json')['versets']
def textes_fr(refs, ctx):
    out = {}
    for r in sorted(refs, key=lambda x: tuple(map(int, x.split(':')))):
        if r in HFR: out[r] = HFR[r]
        else: err(f'{ctx} : pas de traduction pour {r}')
    return out
refs_recits = set()
for q in recits:
    l = q.get('lien') or {}
    if l.get('surah') and l.get('ayah'):
        for a in range(l['ayah'], (l.get('ayah_fin') or l['ayah']) + 1): refs_recits.add(f"{l['surah']}:{a}")
    vi = q.get('verset_indice')
    if vi: refs_recits.add(f"{vi['surah']}:{vi['ayah']}")
fr_recits = textes_fr(refs_recits, 'recits')
# Les 6 236 versets : le parcours de maîtrise les demande tous, pas seulement ceux des questions.
fr_epreuve = textes_fr(REFS, 'epreuve')
# Versets faits seulement de lettres (الم) : montrés par le parcours, jamais demandés.
lettres = [v['ref'] for v in index if v.get('lettres_isolees')]

packs = {
    'regles': REGLES,
    'textes': TEXTES,
    'recits': {'recits': liste_recits, 'questions': recits, 'manches': manches, 'textes_fr': fr_recits},
    'sourates': {'questions': sour},
    'epreuve': {'questions': epr, 'textes_fr': fr_epreuve, 'lettres_isolees': lettres},
    'devine': {'extraits': dev},
    'memorisation': {'versets': index},
    'rappels': {'rappels': rap},
    'invocations': {'invocations': dua},
    'audio': {'lots': L('audio/lots.json'), 'tailles_husary': L('audio/husary-tailles.json')},
}
# --- aucun texte oublié en anglais : à côté d'un texte français affiché, il y a son anglais (`note` et
# `note_en`, `fr` et `en`). Les écrans sont déjà contrôlés un par un dans `traduire`. Un nouveau champ est
# signalé ici, sauf s'il est nommé : identifiant, texte jamais affiché, verset (son anglais est dans l'app).
SANS_ANGLAIS = {'id', 'fait_id', 'niveau', 'type', 'theme', 'themes_secondaires', 'manches',
                'personnage', 'manche_titre', 'raison', 'manches.note',
                'textes_fr', 'rappels.fr', 'invocations.fr_verset', 'invocations.fr_invocation'}
def oublies(o, liste):
    if isinstance(o, list):
        for v in o: yield from oublies(v, liste)
    if not isinstance(o, dict): return
    for k, v in o.items():
        if {k, f'{liste}.{k}'} & SANS_ANGLAIS and not (isinstance(v, list) and v and isinstance(v[0], dict)): continue
        if not isinstance(v, str): yield from oublies(v, k)
        elif k not in ('en', 'ar') and not k.endswith(('_en', '_ar')) and re.search('[a-zà-ÿ]{2}', v):
            if f'{k}_en' not in o and not (k == 'fr' and 'en' in o): yield f"{o.get('id', liste)}.{k}"
for pid in ('recits', 'sourates', 'devine', 'rappels', 'invocations', 'epreuve', 'memorisation'):
    o = list(oublies(packs[pid], pid))
    if o: (err if 'en' in LANGUES else warn)(f"{pid} : {len(o)} texte(s) français sans anglais : {', '.join(o[:5])}")
VAGUE = {'regles': 0, 'textes': 0, 'recits': 1, 'sourates': 1, 'epreuve': 1, 'audio': 2, 'devine': 2, 'memorisation': 3, 'rappels': 0, 'invocations': 0}

if errs:
    print('ÉCHEC :', len(errs), 'erreur(s)'); [print('  -', e) for e in errs[:50]]; sys.exit(1)

out = os.path.join(Q, 'dist'); os.makedirs(os.path.join(out, 'packs'), exist_ok=True)
for f in glob.glob(os.path.join(out, 'packs', '*')):
    try: os.remove(f)  # anciens packs (leur nom contient l'empreinte : un pack inchangé garde le même nom)
    except OSError: pass
man = {'schema': 1, 'genere_le': datetime.datetime.now().isoformat(timespec='seconds'), 'app_version_min': '1.0.0', 'retraits': ret, 'packs': []}
allh = hashlib.sha256()
for pid, data in packs.items():
    raw = json.dumps(data, ensure_ascii=False, separators=(',', ':'), sort_keys=True).encode('utf-8')
    h = hashlib.sha256(raw).hexdigest(); allh.update(h.encode())
    gz = gzip.compress(raw, 9, mtime=0); name = f'{pid}-{h[:12]}.json.gz'
    open(os.path.join(out, 'packs', name), 'wb').write(gz)
    man['packs'].append({'id': pid, 'version': h[:12], 'fichier': f'packs/{name}', 'sha256_json': h,
                         'octets_gz': len(gz), 'octets_json': len(raw), 'requis_des_vague': VAGUE[pid]})
# les retraits et la version minimale ne sont dans aucun pack, et l'app ignore une version déjà installée :
# sans eux ici, un retrait publié le même jour que la version d'avant ne serait jamais lu
allh.update(json.dumps([man['app_version_min'], sorted(ret)]).encode('utf-8'))
man['version_contenu'] = datetime.date.today().strftime('%Y%m%d') + '-' + allh.hexdigest()[:8]
json.dump(man, open(os.path.join(out, 'manifest.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('OK version', man['version_contenu'])
for p in man['packs']: print(f"  {p['id']:13s} {p['octets_gz']/1000:8.1f} Ko gz  ({p['octets_json']/1e6:.2f} Mo json)")
print('  total', round(sum(p['octets_gz'] for p in man['packs'])/1e6, 2), 'Mo gz')
if warns: print('Avertissements :', len(warns)); [print('  -', w) for w in warns[:30]]
