import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/domain/entities/quiz/mastery.dart';
import 'package:wolof_quran/domain/entities/quiz/progress/knowledge_key.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_settings.dart';
import 'package:wolof_quran/domain/usecases/quiz/mastery_usecases.dart';
import 'package:wolof_quran/domain/usecases/quiz/numbers_usecases.dart';
import 'package:wolof_quran/presentation/views/quiz/challenge_page.dart';
import 'package:wolof_quran/presentation/views/quiz/collection_page.dart';
import 'package:wolof_quran/presentation/views/quiz/daily_question_page.dart';
import 'package:wolof_quran/presentation/views/quiz/duel_page.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_page.dart';
import 'package:wolof_quran/presentation/views/quiz/medal_pages.dart';
import 'package:wolof_quran/presentation/views/quiz/memorisation_page.dart';
import 'package:wolof_quran/presentation/views/quiz/numbers_discover_page.dart';
import 'package:wolof_quran/presentation/views/quiz/numbers_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_achievements_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_calendar_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_figures_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_page.dart';
import 'package:wolof_quran/presentation/views/quiz/prayer_goal_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_settings_page.dart';
import 'package:wolof_quran/presentation/views/quiz/recit_page.dart';
import 'package:wolof_quran/presentation/views/quiz/recits_page.dart';

import 'numbers_play.dart';
import 'quiz_game_harness.dart';

const _longestVerse = MasteryStep(
  surah: 2,
  start: 282,
  end: 282,
  verses: [282],
);

/// Not one of the surahs of the prayer: their page is still to start.
const _alAsr = MasteryStep(surah: 103, start: 1, end: 3, verses: [1, 2, 3]);

/// Its audio is not on the phone.
const _alMasad = MasteryStep(
  surah: 111,
  start: 1,
  end: 5,
  verses: [1, 2, 3, 4, 5],
);

/// The route of a page of [quizScreens]: what comes after a space tells
/// apart two states of the same page.
String routeOfScreen(String screen) => screen.split(' ').first;

/// Every page of the quiz that opens on its own: route, arguments and a text
/// that shows it is ready.
final quizScreens = <String, (Object?, String)>{
  QuizHomePage.routeName: (null, 'Choisis ton jeu'),
  DailyQuestionPage.routeName: (null, 'QUESTION DU JOUR'),
  RecitsPage.routeName: (null, 'Récits du Coran'),
  RecitPage.routeName: (RecitArguments('musa'), 'Musa'),
  MedalsPage.routeName: (null, 'Mes médailles'),
  MedalPage.routeName: (MedalArguments('adam'), 'Rejouer le récit'),
  QuizSettingsPage.routeName: (null, 'Réglages du quiz'),
  ChallengePage.routeName: (null, 'Lancer le défi'),
  DuelPage.routeName: (null, 'est parti'),
  MemorisationPage.routeName: (null, 'Mémorisation'),
  CollectionPage.routeName: (null, 'Les 114 sourates'),
  SurahCardPage.routeName: (SurahCardArguments(112), 'Al-Ikhlas'),
  MasteryPage.routeName: (SurahCardArguments(36), 'Les étapes'),
  PrayerGoalPage.routeName: (null, 'Commencer · Al-Fatiha'),
  // The longest verse, alone in its step.
  MasteryDiscoverPage.routeName: (
    MasteryStepArguments(_longestVerse),
    'Je suis prêt',
  ),
  MasteryGamePage.routeName: (
    MasteryGameArguments.practice(_longestVerse),
    'Quelle est sa traduction',
  ),
  '${MasteryDiscoverPage.routeName} by ear': (
    MasteryStepArguments(_longestVerse, MasteryWay.listening),
    'Traduction seule',
  ),
  '${MasteryDiscoverPage.routeName} without its audio': (
    MasteryStepArguments(_alMasad, MasteryWay.listening),
    'Télécharger',
  ),
  '${MasteryGamePage.routeName} by ear': (
    MasteryGameArguments.practice(_longestVerse, MasteryWay.listening),
    'Quel verset est traduit',
  ),
  '${MasteryGamePage.routeName} by ear, the other way': (
    MasteryGameArguments.practice(_alAsr, MasteryWay.listening),
    'Traduction A',
  ),
  NumbersDiscoverPage.routeName: (
    NumberGroupArguments(NumberGroup(67, 72)),
    'Sourates 67 à 72',
  ),
  NumbersGamePage.routeName: (
    NumbersGameArguments.confirmation(),
    'Écris son numéro',
  ),
  PerformancePage.routeName: (null, 'Mes performances'),
  PerformanceCalendarPage.routeName: (null, 'Mon calendrier'),
  PerformanceAchievementsPage.routeName: (null, 'Mes réussites'),
  PerformanceFiguresPage.routeName: (null, 'Tous mes chiffres'),
};

/// A harness with every game open and the story of Adam finished, for
/// [quizScreens]. A game keeps the [language] it was started in.
Future<QuizGameHarness> openQuizScreens(
  WidgetTester tester, {
  String language = 'fr',
}) async {
  late QuizGameHarness h;
  await tester.runAsync(() async {
    h = await QuizGameHarness.create(
      packIds: [
        'regles',
        'textes',
        'recits',
        'sourates',
        'epreuve',
        'devine',
        'memorisation',
      ],
      enabledGames: {
        'defi',
        'duel',
        'collection',
        'maitrise',
        'oreille',
        'ma_priere',
        'memorisation',
      },
    );
    h.language = language;
    h.settings.value = const QuizSettings(reminderOffered: true);
    var game = await h.startManche('m-adam-1');
    while (game.current != null) {
      game = (await h.answer(game, correct: true)).session;
    }
    // Cached futures must start outside the fake clock.
    await h.services.quizHome();
    await h.challenge.load();
    await h.memorisation.load();
    // Already shown: the page has nothing to write while the test ends.
    await h.masteryRepository.discover([
      for (final way in MasteryWay.values) KnowledgeKey.verse(2, 282, way),
      for (final ayah in _alAsr.verses)
        KnowledgeKey.verse(103, ayah, MasteryWay.listening),
    ]);
    await h.startMastery.practice(_longestVerse, MasteryWay.listening);
    var heard = (await h.startMastery.practice(_alAsr, MasteryWay.listening))!;
    // Up to the first question whose choices are heard.
    while (!MasteryItems.choosesSound(heard.items[heard.current!.itemIndex])) {
      heard = (await h.answer(
        heard,
        correct: true,
        recorder: h.recordMastery,
      )).session;
    }
    h.sounds.missing.add(111);
    await h.startMastery.practice(_longestVerse);
    // Learned the day before: they wait to be typed.
    await h.learnNumbers(const NumberGroup(1, 6));
    h.nextDay();
    await h.numbers.start.confirm();
    await h.services.resources();
  });
  addTearDown(() => tester.runAsync(h.dispose));
  return h;
}
