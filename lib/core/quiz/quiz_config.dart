// Build-time switches and addresses of the quiz.

/// Folder that holds the hosted quiz `manifest.json` and its `packs/`.
///
/// Override with `--dart-define=QUIZ_CONTENT_URL=https://…/`.
const String quizContentBaseUrl = String.fromEnvironment(
  'QUIZ_CONTENT_URL',
  defaultValue:
      'https://raw.githubusercontent.com/saliouseck2009/wolof_quran_content/main/',
);

/// Shows the quiz prototype entry on the home page. Off in release builds
/// unless built with `--dart-define=QUIZ_PROTOTYPE=true`.
const bool quizPrototypeEnabled = bool.fromEnvironment('QUIZ_PROTOTYPE');

/// Packs the prototype installs: rules, interface texts and the stories.
const List<String> quizPrototypePackIds = ['regles', 'textes', 'recits'];
