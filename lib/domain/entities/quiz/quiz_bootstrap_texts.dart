import 'quiz_texts.dart';

/// Texts of the screens shown before the `textes` pack is installed
/// (FunContenuPrep, FunContenuHorsLigne, app update needed): the only quiz
/// texts written in the code. Copied from the `contenu` section of
/// `docs/quiz/textes/textes-quiz.json`; a test keeps both identical.
const QuizTexts quizBootstrapTexts = QuizTexts({
  'contenu': {
    'titre': 'Quiz',
    'prep_titre': 'Je prépare tes questions…',
    'prep_sous_titre': 'Une seule fois, quelques secondes.',
    'prep_paquet': 'Récits et versets',
    'prep_taille': '{fait} / {total} Mo',
    'prep_hors_ligne': 'Ensuite, le quiz marche sans connexion.',
    'prep_mises_a_jour':
        'Les questions se mettent à jour toutes seules quand on en corrige ou en ajoute.',
    'prep_bouton_attente': 'Commencer · bientôt prêt',
    'prep_bouton': 'Commencer',
    'hors_ligne_titre': 'Il me faut une connexion, juste une fois',
    'hors_ligne_texte':
        'Pour ta première visite, le quiz télécharge ses questions (0,1 Mo). Ensuite, il marche sans connexion.',
    'hors_ligne_badge': 'Pas de connexion pour l’instant',
    'reessayer': 'Réessayer',
    'retour_lecture': 'Retour à la lecture',
    'maj_titre': 'Une mise à jour de l’app est nécessaire',
    'maj_texte':
        'Les questions du quiz demandent la version {version} de Coran Wolof. Mets l’app à jour pour continuer.',
    'maj_bouton': 'Mettre à jour l’app',
  },
});
