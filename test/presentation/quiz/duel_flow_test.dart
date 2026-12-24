import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/core/quiz/quiz_motion.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_schema.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_settings.dart';
import 'package:wolof_quran/domain/entities/quiz/surah_facts_catalog.dart';
import 'package:wolof_quran/domain/usecases/quiz/question_pool.dart';
import 'package:wolof_quran/presentation/views/quiz/duel_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/duel_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_text_styles.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';
import '../../support/quiz/sound_log.dart';

void main() {
  late QuizGameHarness h;

  /// The right answer for each question or, as they all ask the same one,
  /// for each verse.
  final answers = <String, String>{};

  String verseText(int surah, int from, int to) => [
    for (var ayah = from; ayah <= to; ayah++) quran.getVerse(surah, ayah),
  ].join(' ۝ ');

  Future<void> create(WidgetTester tester, {bool enabled = true}) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates', 'devine'],
        enabledGames: {if (enabled) 'duel'},
      );
      // Cached futures must start outside the fake clock.
      await h.services.quizHome();
      for (final theme in [QuestionTheme.stories, QuestionTheme.surahs]) {
        for (final item in await h.duel.draw(theme: theme, count: 1000)) {
          if (item.game == 'devine') continue;
          answers[frenchSpaces(item.question)] = item.correctChoice.text;
        }
      }
      final facts = (await h.surahFacts.catalog())!;
      final names = facts.names;
      for (var surah = 1; surah <= 114; surah++) {
        for (final kind in SurahFactKind.values) {
          for (final wording in facts.questionsOf(surah, kind)) {
            answers[frenchSpaces(wording.question)] = wording.choices
                .firstWhere((c) => c.correct)
                .text;
          }
        }
      }
      for (final excerpt in (await h.devine.catalog()).excerpts) {
        answers[verseText(excerpt.surah, excerpt.startAyah, excerpt.endAyah)] =
            names[excerpt.surah]!;
      }
      await h.services.resources();
    });
    addTearDown(() => tester.runAsync(h.dispose));
  }

  void size(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> open(WidgetTester tester, Widget page, {double scale = 1}) =>
      tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: page,
          onGenerateRoute: (settings) => quizTestRoutes(settings, h.services),
        ),
      );

  Finder key(String value) => find.byKey(ValueKey(value));
  Finder answer(int player, int number, int index) =>
      key('duel-$player-$number-$index');

  Future<void> ready(WidgetTester tester) async {
    await pumpUntilFound(tester, key('duel-ready-1'));
    await tester.ensureVisible(key('duel-ready-1'));
    await tester.ensureVisible(key('duel-ready-2'));
    await tester.pump();
    await tester.tap(key('duel-ready-1'));
    await tester.pump();
    expect(find.text("C'est bon !"), findsOneWidget);
    await tester.tap(key('duel-ready-2'));
    await tester.pump();
    await tester.pump();
  }

  Future<void> start(
    WidgetTester tester, {
    QuestionTheme theme = QuestionTheme.stories,
    int count = 5,
    double scale = 1,
  }) async {
    await open(
      tester,
      DuelGamePage(
        arguments: DuelGameArguments(
          names: ('Awa', 'Moussa'),
          count: count,
          theme: theme,
        ),
        services: h.services,
      ),
      scale: scale,
    );
    await ready(tester);
  }

  /// What tells the question on screen: its words, or its verse.
  String shown(WidgetTester tester) => tester
      .widgetList<Text>(find.byType(Text))
      .map((text) => text.data)
      .firstWhere(answers.containsKey)!;

  /// The right answer on screen, the same on both halves.
  String rightAnswer(WidgetTester tester) => answers[shown(tester)]!;

  int indexOf(WidgetTester tester, int number, {required bool right}) {
    final text = rightAnswer(tester);
    for (var i = 0; ; i++) {
      final found = find
          .descendant(of: answer(1, number, i), matching: find.text(text))
          .evaluate()
          .isNotEmpty;
      if (found == right) return i;
    }
  }

  String score(WidgetTester tester, int player) =>
      tester.widget<Text>(key('duel-score-$player')).data!;

  Future<void> save(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump();
    }
  }

  /// Player one right, player two wrong, until the end.
  Future<void> playAll(WidgetTester tester, int count) async {
    for (var number = 1; number <= count; number++) {
      await tester.tap(answer(1, number, indexOf(tester, number, right: true)));
      await tester.tap(
        answer(2, number, indexOf(tester, number, right: false)),
      );
      await tester.pump();
      expect(find.text('Raté'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump();
    }
  }

  testWidgets('from the home to the end, then a rematch', (tester) async {
    await create(tester);
    size(tester, const Size(390, 1600));
    await open(tester, QuizHomePage(services: h.services));
    await pumpUntilFound(tester, key('home-duel'));
    expect(find.text('2 joueurs, 1 téléphone'), findsOneWidget);
    await tapAndSettle(tester, key('home-duel'), until: key('duel-start'));
    await tester.enterText(key('duel-name-1'), ' Awa ');
    for (final theme in ['Tout mélanger', 'Récits', 'Sourates']) {
      expect(find.text(theme), findsOneWidget);
    }
    await tapAndSettle(tester, key('duel-start'), until: key('duel-ready-1'));
    expect(h.settings.value.duelNames, ('Awa', ''));
    expect(h.awake, isTrue);
    expect(find.text('5 questions'), findsOneWidget);
    await ready(tester);
    final first = shown(tester);
    expect(find.text(first), findsNWidgets(2));
    expect(find.text('0:20'), findsNWidgets(2));
    await playAll(tester, 5);
    expect(find.text('Victoire, Awa !'), findsOneWidget);
    expect(find.text('Bien joué, Joueur 2 !'), findsOneWidget);
    expect(find.text('75 – 0'), findsOneWidget);
    expect(find.text('5 / 5 justes'), findsOneWidget);
    await save(tester);
    expect(
      await tester.runAsync(() => h.database.db.query(QuizSchema.duels)),
      hasLength(1),
    );

    await tester.tap(key('duel-again-2'));
    await ready(tester);
    expect(score(tester, 1), '0');
    await playAll(tester, 5);
    await save(tester);
    expect(
      await tester.runAsync(() => h.database.db.query(QuizSchema.duels)),
      hasLength(2),
    );
    await tapAndSettle(tester, key('duel-leave'), until: key('duel-start'));
    // The page goes at the end of its transition.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(h.awake, isFalse);
    // The names are offered again.
    await tester.pumpWidget(const SizedBox());
    await open(tester, DuelPage(services: h.services));
    await pumpUntilFound(tester, find.text('Awa'));
  });

  testWidgets('two fingers in the same frame are both taken; the first one '
      'down wins the bonus even when it is lifted last', (tester) async {
    await create(tester);
    size(tester, const Size(390, 844));
    await start(tester);
    final right = indexOf(tester, 1, right: true);
    final one = await tester.createGesture(pointer: 11);
    final two = await tester.createGesture(pointer: 12);
    await one.down(
      tester.getCenter(answer(1, 1, right)),
      timeStamp: const Duration(milliseconds: 500),
    );
    await two.down(
      tester.getCenter(answer(2, 1, right)),
      timeStamp: const Duration(milliseconds: 503),
    );
    await two.up(timeStamp: const Duration(milliseconds: 560));
    await one.up(timeStamp: const Duration(milliseconds: 600));
    await tester.pump();
    expect((score(tester, 1), score(tester, 2)), ('15', '10'));
    expect(find.textContaining('Verset '), findsNWidgets(2));
    expect(find.text('+10 · +5 rapidité'), findsOneWidget);
    expect(find.text('+10'), findsOneWidget);
  });

  testWidgets('an answer is final and stays hidden until the result', (
    tester,
  ) async {
    await create(tester);
    size(tester, const Size(390, 844));
    await start(tester);
    final right = indexOf(tester, 1, right: true);
    final wrong = indexOf(tester, 1, right: false);
    await tester.tap(answer(1, 1, wrong));
    await tester.pump();
    expect(find.text('Réponse envoyée · on attend Moussa'), findsOneWidget);
    final looks = {
      for (var i = 0; i < 3; i++)
        tester
            .widget<AnimatedOpacity>(
              find.descendant(
                of: answer(1, 1, i),
                matching: find.byType(AnimatedOpacity),
              ),
            )
            .opacity,
    };
    expect(looks, {0.45});
    await tester.tap(answer(1, 1, right));
    await tester.tap(answer(2, 1, right));
    await tester.pump();
    expect((score(tester, 1), score(tester, 2)), ('0', '15'));
  });

  testWidgets('« Sons » on: one sound for both players, right when one of them '
      'found it', (tester) async {
    final log = logQuizSounds();
    await create(tester);
    h.settings.value = const QuizSettings(sounds: true);
    size(tester, const Size(390, 844));
    await start(tester);
    await tester.tap(answer(1, 1, indexOf(tester, 1, right: false)));
    await tester.pump();
    expect(log, isEmpty, reason: 'the first answer stays secret');
    await tester.tap(answer(2, 1, indexOf(tester, 1, right: true)));
    await tester.pump();
    expect(log, ['right']);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();

    final wrong = indexOf(tester, 2, right: false);
    await tester.tap(answer(1, 2, wrong));
    await tester.tap(answer(2, 2, wrong));
    await tester.pump();
    expect(log, ['right', 'wrong']);
    await tester.pump(const Duration(seconds: 4));
    await tester.pump();

    // Nobody answers: the time runs out.
    await tester.pump(const Duration(seconds: 21));
    await tester.pump();
    expect(log, ['right', 'wrong', 'wrong']);
  });

  testWidgets('the points won fly to the score; the time of the next question '
      'starts once it is in place', (tester) async {
    await create(tester);
    size(tester, const Size(390, 844));
    await start(tester);
    final flying = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration! as BoxDecoration).shape == BoxShape.circle &&
          w.constraints?.maxWidth == 14,
    );
    expect(flying, findsNothing);
    await tester.tap(answer(1, 1, indexOf(tester, 1, right: true)));
    await tester.tap(answer(2, 1, indexOf(tester, 1, right: false)));
    await tester.pump();
    // The score is right from the start; only the winner gets a point.
    expect((score(tester, 1), score(tester, 2)), ('15', '0'));
    await tester.pump(const Duration(milliseconds: 100));
    final from = tester.getCenter(flying);
    await tester.pump(const Duration(milliseconds: 200));
    final then = tester.getCenter(flying);
    final goal = tester.getCenter(key('duel-score-1'));
    expect((then - goal).distance, lessThan((from - goal).distance));
    await tester.pump(const Duration(milliseconds: 400));
    expect(flying, findsNothing);

    await tester.pump(const Duration(milliseconds: 3300));
    expect(answer(1, 2, 0), findsOneWidget);
    await tester.pump(QuizMotion.turn);
    expect(find.text('0:20'), findsNWidgets(2));
    await tester.pump(const Duration(milliseconds: 900));
    expect(find.text('0:20'), findsNWidgets(2));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('0:19'), findsNWidgets(2));
  });

  testWidgets('pause: the button, back and the app in the background; the '
      'question is hidden and the time waits', (tester) async {
    await create(tester);
    size(tester, const Size(390, 844));
    await start(tester);
    final question = shown(tester);
    await tester.pump(const Duration(seconds: 12));
    expect(find.text('0:08'), findsNWidgets(2));

    await tester.tap(key('duel-pause'));
    await tester.pump(const Duration(minutes: 2));
    expect(find.text('Duel en pause'), findsNWidgets(2));
    expect(find.text(question), findsNothing);
    await tester.tap(find.text('Reprendre').first);
    await tester.pump();
    await tester.pump();
    expect(find.text('0:08'), findsNWidgets(2));

    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Duel en pause'), findsNWidgets(2));
    await tester.tap(find.text('Reprendre').last);
    await tester.pump();

    // A result waits too.
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('Temps écoulé'), findsNWidgets(2));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(minutes: 1));
    expect(find.text('Duel en pause'), findsNWidgets(2));

    await tester.tap(find.text('Arrêter le duel').first);
    await save(tester);
    // The page goes at the end of its transition.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(h.awake, isFalse);
    expect(
      await tester.runAsync(() => h.database.db.query(QuizSchema.duels)),
      isEmpty,
    );
  });

  testWidgets('portrait during the duel, then given back', (tester) async {
    final calls = <Object?>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'SystemChrome.setPreferredOrientations') {
          calls.add(call.arguments);
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await create(tester);
    size(tester, const Size(390, 844));
    await start(tester);
    expect(calls, [
      ['DeviceOrientation.portraitUp'],
    ]);
    await tester.pumpWidget(const SizedBox());
    expect(calls.last, isEmpty);
  });

  testWidgets('a duel turned off has no tile', (tester) async {
    await create(tester, enabled: false);
    final home = await tester.runAsync(() => h.services.quizHome());
    expect(home!.duel, isFalse);
  });

  for (final (theme, total) in [
    (QuestionTheme.stories, 132),
    (QuestionTheme.surahs, 400),
  ]) {
    testWidgets('every question of ${theme.id} fits or scrolls at 320 x 640 '
        'with text x2', (tester) async {
      await create(tester);
      size(tester, const Size(320, 640));
      tester.view.viewPadding = const FakeViewPadding(top: 47, bottom: 34);
      await start(tester, theme: theme, count: total, scale: 2);
      for (var number = 1; number <= total; number++) {
        final last = answer(1, number, 2);
        if (last.evaluate().isNotEmpty) {
          await tester.ensureVisible(last);
          await tester.pump();
          expect(last.hitTestable(), findsOneWidget);
        }
        // Its time starts once it is in place.
        await tester.pump(const Duration(seconds: 20) + QuizMotion.turn);
        await tester.pump();
        // The right answer is in sight with the result, on both halves.
        final right = indexOf(tester, number, right: true);
        for (final player in [1, 2]) {
          final view = tester.getRect(key('duel-scroll-$player-$number'));
          final shown = tester.getRect(answer(player, number, right));
          // A few answers are taller than the room left: they show in part.
          expect(
            shown.height > view.height
                ? shown.overlaps(view)
                : view.inflate(0.5).top <= shown.top &&
                      shown.bottom <= view.inflate(0.5).bottom,
            isTrue,
            reason: '$number: $shown in $view',
          );
        }
        // The reference of a verse comes with its result.
        if (key('duel-verse-1').evaluate().isNotEmpty) {
          expect(find.textContaining('Verset '), findsNWidgets(2));
        }
        await tester.pump(const Duration(seconds: 4));
      }
      expect(find.text('Égalité !'), findsNWidgets(2));
      await save(tester);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('the start page and the pause fit at 320 x 640, text x2', (
    tester,
  ) async {
    await create(tester);
    size(tester, const Size(320, 640));
    await open(tester, DuelPage(services: h.services), scale: 2);
    await pumpUntilFound(tester, key('duel-start'));
    await tester.drag(find.byType(ListView), const Offset(0, -600));
    await tester.pump();
    await tester.tap(key('duel-theme-sourates'));
    await start(tester, scale: 2);
    await tester.tap(key('duel-pause'));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
