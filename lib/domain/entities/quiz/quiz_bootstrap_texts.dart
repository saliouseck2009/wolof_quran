import 'quiz_texts.dart';

/// Texts of the screens shown before the `textes` pack is installed
/// (FunContenuPrep, FunContenuHorsLigne, app update needed): the only quiz
/// texts written in the code. Copied from the `contenu` section of
/// `docs/quiz/textes/textes-quiz.json` and of its English translation; a
/// test keeps them identical. [language] is the one of the app: English in
/// English, French otherwise.
QuizTexts quizBootstrapTexts(String language) =>
    language == 'en' ? _english : _french;

const QuizTexts _french = QuizTexts({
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
        'Pour ta première visite, le quiz télécharge ses questions (moins de 1 Mo). Ensuite, il marche sans connexion.',
    'hors_ligne_badge': 'Pas de connexion pour l’instant',
    'reessayer': 'Réessayer',
    'retour_lecture': 'Retour à la lecture',
    'maj_titre': 'Une mise à jour de l’app est nécessaire',
    'maj_texte':
        'Les questions du quiz demandent la version {version} de Coran Wolof. Mets l’app à jour pour continuer.',
    'maj_bouton': 'Mettre à jour l’app',
  },
});

const QuizTexts _english = QuizTexts({
  'contenu': {
    'titre': 'Quiz',
    'prep_titre': 'Getting your questions ready…',
    'prep_sous_titre': 'Only once, a few seconds.',
    'prep_paquet': 'Stories and verses',
    'prep_taille': '{fait} / {total} MB',
    'prep_hors_ligne': 'After that, the quiz works offline.',
    'prep_mises_a_jour':
        'The questions update by themselves when we correct or add some.',
    'prep_bouton_attente': 'Start · almost ready',
    'prep_bouton': 'Start',
    'hors_ligne_titre': 'I need a connection, just once',
    'hors_ligne_texte':
        'For your first visit, the quiz downloads its questions (less than 1 MB). After that, it works offline.',
    'hors_ligne_badge': 'No connection for now',
    'reessayer': 'Try again',
    'retour_lecture': 'Back to reading',
    'maj_titre': 'The app needs an update',
    'maj_texte':
        'The quiz questions need version {version} of Coran Wolof. Update the app to continue.',
    'maj_bouton': 'Update the app',
  },
}, language: 'en');
