import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/core/services/reminder_audio.dart';
import 'package:wolof_quran/core/services/tafsir_verse_player.dart';
import 'package:wolof_quran/domain/entities/quiz/memorisation.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_audio_storage.dart';
import 'package:wolof_quran/domain/entities/quiz/session/quiz_session.dart';
import 'package:wolof_quran/presentation/views/quiz/memorisation_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/memorisation_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_settings_page.dart';
import 'package:wolof_quran/presentation/views/quiz/revision_game_page.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_text_styles.dart';

import '../../support/quiz/quiz_game_harness.dart';
import '../../support/quiz/quiz_page_harness.dart';
import 'quiz_audio_storage_test.dart' show FakeAudioStorage;

class _FakeAudio implements ReminderAudio {
  final ValueNotifier<String?> _playing = ValueNotifier(null);
  final recited = <String>[];
  bool available = true;

  @override
  ValueListenable<String?> get playing => _playing;

  @override
  final ValueNotifier<double> heard = ValueNotifier(0);

  @override
  Future<bool> playRecitation(String key, int surah, int start, int end) async {
    recited.add('$surah:$start-$end');
    if (available) _playing.value = 'recitation:$key';
    return available;
  }

  @override
  Future<void> stop() async => _playing.value = null;

  @override
  Future<TafsirVerseFile?> tafsirFile(int surah, int ayah) async =>
      (path: 'x.mp3', duration: null);

  @override
  Future<bool> playTafsir(int surah, int ayah) async => true;
}

void main() {
  late QuizGameHarness h;
  const ikhlas = MemoZone(MemoZoneKind.surah, [112]);
  const juz30 = MemoZone(MemoZoneKind.juz, [30]);
  final question = find.byKey(const ValueKey('answer-0'));
  final next = find.byKey(const ValueKey('memo-next'));
  final start = find.byKey(const ValueKey('memo-start'));

  Future<void> create(WidgetTester tester, {_FakeAudio? audio}) async {
    await tester.runAsync(() async {
      h = await QuizGameHarness.create(
        packIds: ['regles', 'textes', 'recits', 'sourates', 'memorisation'],
        enabledGames: {'memorisation'},
      );
      h.audio = audio;
      // Built in an isolate, in real time.
      await h.memorisation.load();
    });
    addTearDown(() => tester.runAsync(h.dispose));
  }

  void screen(WidgetTester tester, Size size) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<void> open(
    WidgetTester tester,
    String route, {
    Object? arguments,
    double scale = 1,
  }) => tester.pumpWidget(
    MaterialApp(
      key: UniqueKey(),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      onGenerateInitialRoutes: (_) => [
        quizTestRoutes(
          RouteSettings(name: route, arguments: arguments),
          h.services,
        ),
      ],
      onGenerateRoute: (settings) => quizTestRoutes(settings, h.services),
    ),
  );

  Future<QuizItem> onScreen(WidgetTester tester) async {
    final session = (await tester.runAsync(h.memorisation.start.resume))!;
    return session.items[session.current!.itemIndex];
  }

  Future<void> answer(WidgetTester tester, {required bool right}) async {
    final item = await onScreen(tester);
    final index = right
        ? item.correctIndex
        : item.choices.indexWhere((choice) => !choice.correct);
    final button = find.byKey(ValueKey('answer-$index'));
    await tester.ensureVisible(button);
    await tester.pump();
    // Its top: a long verse is higher than a small screen.
    await tester.tapAt(tester.getTopLeft(button) + const Offset(40, 30));
    await pumpUntilFound(tester, next);
    await tester.pump(const Duration(milliseconds: 400));
    expect(
      find.text(right ? 'Bonne réponse !' : 'Pas cette fois'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  }

  testWidgets('from the home to the report of the juz 30, and back', (
    tester,
  ) async {
    await create(tester);
    screen(tester, const Size(390, 1500));
    await open(tester, QuizHomePage.routeName);
    final tile = find.byKey(const ValueKey('home-memorisation'));
    await pumpUntilFound(tester, tile);
    expect(find.text('Teste ce que tu connais par cœur'), findsOneWidget);

    await tapAndSettle(tester, tile, until: start);
    expect(find.text('Juz 30 · 37 sourates · 564 versets'), findsOneWidget);
    expect(find.text('Commencer · Juz 30 · 10 questions'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('memo-traps')));
    await tapAndSettle(tester, start, until: question);
    expect(findStep(1, 10), findsOneWidget);
    expect(find.text('JUZ 30 · PIÈGES'), findsOneWidget);

    for (var i = 0; i < 10; i++) {
      final item = await onScreen(tester);
      expect(
        find.text(quran.getVerse(item.link.surah, item.link.ayah)),
        findsOneWidget,
      );
      await answer(tester, right: i >= 2);
      await tapAndSettle(
        tester,
        next,
        until: i < 9 ? question : find.byKey(const ValueKey('memo-score')),
      );
    }
    // The score goes up to its value.
    await pumpUntilFound(tester, find.text('8 / 10', findRichText: true));
    expect(find.text('Réussite aux exercices : 80 %'), findsOneWidget);
    expect(find.text('sur 10 versets vus, zone de 564'), findsOneWidget);
    expect(
      find.text('2 versets ratés sont envoyés dans ta révision.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);

    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('memo-change')),
      until: find.text(
        'Réussite aux exercices : 80 % sur 10 versets vus, zone de 564',
      ),
    );
    // Back on the home: the zone and its success.
    await tester.pageBack();
    await pumpUntilFound(tester, find.text('Juz 30 · 80 % de réussite'));
  });

  testWidgets('Al-Ikhlas: 3 questions, and a wider zone offered', (
    tester,
  ) async {
    await create(tester);
    screen(tester, const Size(390, 1100));
    await open(tester, MemorisationPage.routeName);
    await pumpUntilFound(tester, start);
    await tester.tap(find.byKey(const ValueKey('memo-tab-sourate')));
    await tester.pump();
    expect(find.text('Choisis au moins une zone'), findsWidgets);
    final cell = find.byKey(const ValueKey('memo-sourate-112'));
    await tester.scrollUntilVisible(
      cell,
      300,
      scrollable: find.descendant(
        of: find.byType(GridView),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.tap(cell);
    await tester.pump();
    expect(find.text('Al-Ikhlas · 4 versets'), findsOneWidget);
    expect(find.text('Commencer · Al-Ikhlas · 3 questions'), findsOneWidget);
    expect(
      find.textContaining('3 questions possibles sur cette zone.'),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const ValueKey('memo-widen-sourate')));
    await tester.pump();
    expect(find.textContaining('3 sourates'), findsWidgets);
    expect(find.byKey(const ValueKey('memo-small')), findsNothing);

    // Two more taps: Al-Ikhlas alone again, played as it is.
    await tester.tap(find.byKey(const ValueKey('memo-sourate-111')));
    await tester.tap(find.byKey(const ValueKey('memo-sourate-113')));
    await tester.pump();
    await tapAndSettle(tester, start, until: question);
    expect(findStep(1, 3), findsOneWidget);
    expect(
      find.text(frenchSpaces('Quel verset vient après ?')),
      findsOneWidget,
    );
  });

  testWidgets('a game in progress: resumed, or given up for a new one', (
    tester,
  ) async {
    await create(tester);
    screen(tester, const Size(390, 1300));
    await tester.runAsync(() async {
      await h.answer(
        await h.memorisation.start(zone: juz30, count: 20, traps: false),
        correct: true,
      );
    });
    await open(tester, MemorisationPage.routeName);
    await pumpUntilFound(tester, find.text('Tu as une partie en cours'));
    expect(find.text('Juz 30 · question 2 sur 20'), findsOneWidget);
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('memo-resume')),
      until: question,
    );
    expect(find.text('2 / 20'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('quiz-close')));
    await tester.pumpAndSettle();
    await tapAndSettle(
      tester,
      find.text("Arrêter pour l'instant"),
      until: start,
    );

    await tapAndSettle(
      tester,
      start,
      until: find.byKey(const ValueKey('memo-sheet-new')),
    );
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('memo-sheet-new')),
      until: question,
    );
    expect(find.text('1 / 20'), findsOneWidget);
  });

  testWidgets('the recitation: before the answer without the tafsir, both '
      'after; never needed to play', (tester) async {
    final audio = _FakeAudio();
    await create(tester, audio: audio);
    screen(tester, const Size(390, 1300));
    await open(
      tester,
      MemorisationGamePage.routeName,
      arguments: const MemorisationGameArguments(
        zone: ikhlas,
        count: 10,
        traps: false,
      ),
    );
    await pumpUntilFound(tester, question);
    final item = await onScreen(tester);
    expect(find.text("Écouter l'explication en wolof"), findsNothing);
    await tester.tap(find.text('Écouter'));
    await tester.pump();
    expect(audio.recited, ['112:${item.link.ayah}-${item.link.ayah}']);
    expect(find.text('Arrêter'), findsOneWidget);
    await answer(tester, right: true);
    expect(find.text("Écouter l'explication en wolof"), findsWidgets);
    await tapAndSettle(tester, next, until: question);
    expect(audio.playing.value, isNull);

    // Offline and not in the cache: said once, the game goes on.
    audio.available = false;
    await tester.tap(find.text('Écouter'));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining("n'est pas disponible"), findsOneWidget);
    await answer(tester, right: false);
  });

  testWidgets('a refrain is shown with the verse before it', (tester) async {
    await create(tester);
    screen(tester, const Size(390, 1500));
    late QuizSession session;
    await tester.runAsync(() async {
      session = await h.memorisation.start(
        zone: const MemoZone(MemoZoneKind.surah, [55]),
        count: 40,
        traps: true,
      );
      while (session.items[session.current!.itemIndex].context['previous'] ==
          null) {
        session = (await h.answer(session, correct: true)).session;
      }
    });
    final item = session.items[session.current!.itemIndex];
    await open(
      tester,
      MemorisationGamePage.routeName,
      arguments: const MemorisationGameArguments.resume(),
    );
    await pumpUntilFound(tester, question);
    expect(find.text("Le verset d'avant"), findsOneWidget);
    expect(find.text(quran.getVerse(55, item.link.ayah - 1)), findsOneWidget);
  });

  testWidgets('a mistake is asked again in the revision, verse shown', (
    tester,
  ) async {
    await create(tester);
    screen(tester, const Size(390, 1300));
    await tester.runAsync(() async {
      var session = await h.memorisation.start(
        zone: juz30,
        count: 10,
        traps: false,
      );
      while (session.current != null) {
        session = (await h.answer(session, correct: false)).session;
      }
      h.nextDay();
      // Prepared in real time, like the caches it fills.
      await h.startRevision();
      await h.services.resources();
    });
    await open(tester, RevisionGamePage.routeName);
    await pumpUntilFound(tester, question);
    final revision = (await tester.runAsync(
      () => h.progress.inProgress(QuizSessionKind.revision, 'revision'),
    ))!;
    expect(
      find.text(revision.items.first.context['revision_lead']!),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the recitation of the juz: offered once, never imposed', (
    tester,
  ) async {
    await create(tester);
    final files = FakeAudioStorage()
      ..value = const QuizAudioStorageState(
        usedBytes: 0,
        lots: [],
        wifi: false,
        juz: [
          QuizAudioLot(
            level: 'juz-30',
            verseCount: 564,
            cachedVerses: 0,
            totalBytes: 15000000,
            cachedBytes: 0,
          ),
        ],
      );
    h.audioStorage = files;
    screen(tester, const Size(390, 1300));
    await open(tester, MemorisationPage.routeName);
    await pumpUntilFound(tester, find.text('Juz 30 à télécharger · 15,0 Mo'));
    final sheet = find.text('Juz 30 pas encore téléchargé');
    await tapAndSettle(tester, start, until: sheet);
    expect(find.textContaining("Tu n'es pas en Wi-Fi"), findsOneWidget);
    // Closed without an answer: nothing starts, nothing is downloaded.
    await tester.tapAt(const Offset(200, 60));
    await tester.pumpAndSettle();
    expect(start, findsOneWidget);
    expect(files.juzCalls, isEmpty);

    // Not offered again before a game, still there on the line.
    final line = find.byKey(const ValueKey('memo-recitation'));
    await tapAndSettle(tester, line, until: sheet);
    await tapAndSettle(
      tester,
      find.byKey(const ValueKey('juz-download')),
      until: start,
    );
    expect(files.juzCalls, [(30, true)]);
    await tapAndSettle(tester, start, until: question);
  });

  testWidgets('« Tout recommencer » says how many verses go', (tester) async {
    await create(tester);
    late ResetSummary summary;
    await tester.runAsync(() async {
      await h.answer(
        await h.memorisation.start(zone: juz30, count: 10, traps: false),
        correct: true,
      );
      summary = await ResetSummary.load(h.services);
    });
    expect(summary.memorisedVerses, 1);
    final texts = (await tester.runAsync(h.services.textsRepository.texts))!;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: ResetSheet(texts: texts, summary: summary),
          ),
        ),
      ),
    );
    expect(find.text('1 verset testé en mémorisation'), findsOneWidget);
  });

  testWidgets('320 wide with text twice as large: zone, longest verses, '
      'report', (tester) async {
    await create(tester);
    screen(tester, const Size(320, 640));
    await open(tester, MemorisationPage.routeName, scale: 2);
    await pumpUntilFound(tester, start);
    for (final kind in MemoZoneKind.values) {
      final tab = find.byKey(ValueKey('memo-tab-${kind.id}'));
      await tester.ensureVisible(tab);
      await tester.tap(tab);
      await tester.pump();
      expect(tester.takeException(), isNull, reason: kind.id);
    }

    // Around 2:282, the longest verse of the Quran.
    final catalog = (await tester.runAsync(h.memorisationRepository.catalog))!;
    final long = MemoGenerator(catalog);
    final quarter = catalog.verses[catalog.indexOf('2:282')!].quarter;
    final zone = MemoZone(MemoZoneKind.quarter, [quarter]);
    expect(long.playable(zone), isNotEmpty);
    await open(
      tester,
      MemorisationGamePage.routeName,
      arguments: MemorisationGameArguments(zone: zone, count: 40, traps: true),
      scale: 2,
    );
    await pumpUntilFound(tester, question);
    var seen = false;
    while (next.evaluate().isEmpty) {
      final item = await onScreen(tester);
      seen |= item.context['memo_refs']!.contains('2:282');
      await answer(tester, right: false);
      final last = (await tester.runAsync(h.memorisation.start.resume)) == null;
      await tapAndSettle(
        tester,
        next,
        until: last ? find.byKey(const ValueKey('memo-score')) : question,
      );
      expect(tester.takeException(), isNull);
      if (last) break;
    }
    expect(seen, isTrue);
    await tester.drag(find.byType(ListView), const Offset(0, -3000));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
