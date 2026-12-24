import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/navigation/app_routes.dart';
import 'package:wolof_quran/core/navigation/quiz_page_route.dart';
import 'package:wolof_quran/core/quiz/quiz_motion.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_texts.dart';
import 'package:wolof_quran/presentation/views/quiz/revision_end_page.dart';
import 'package:wolof_quran/presentation/widgets/quiz/challenge_hearts.dart';
import 'package:wolof_quran/presentation/widgets/quiz/medal_coin.dart';
import 'package:wolof_quran/presentation/widgets/quiz/number_keypad.dart';
import 'package:wolof_quran/presentation/widgets/quiz/quiz_stage.dart';

const _frame = Duration(milliseconds: 16);

void main() {
  /// Plays [time], one frame after the other, with [look] at each of them.
  Future<void> play(
    WidgetTester tester,
    Duration time, [
    VoidCallback? look,
  ]) async {
    for (var past = Duration.zero; past < time; past += _frame) {
      await tester.pump(_frame);
      look?.call();
    }
  }

  void reduce(WidgetTester tester) {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  /// How much of [finder] is seen: every fade above it.
  double opacityOf(WidgetTester tester, Finder finder) {
    var opacity = 1.0;
    for (final e
        in find
            .ancestor(of: finder, matching: find.byType(Opacity))
            .evaluate()) {
      opacity *= (e.widget as Opacity).opacity;
    }
    for (final e
        in find
            .ancestor(of: finder, matching: find.byType(FadeTransition))
            .evaluate()) {
      opacity *= (e.widget as FadeTransition).opacity.value;
    }
    return opacity;
  }

  group('a page', () {
    const verse = 'the verse';
    final tile = find.byKey(const ValueKey('tile'));

    Route<dynamic> route(RouteSettings settings) => AppRoutes.quizRoute(
      settings: settings,
      view: const Scaffold(body: Center(child: Text(verse))),
    );

    Future<void> openHome(
      WidgetTester tester,
      String name, {
      bool fromTile = true,
      TargetPlatform platform = TargetPlatform.android,
    }) => tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(platform: platform),
        onGenerateRoute: route,
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomLeft,
            child: SizedBox(
              width: 100,
              height: 60,
              child: Builder(
                builder: (context) {
                  void open() => Navigator.of(context).pushNamed(name);
                  return GestureDetector(
                    key: const ValueKey('tile'),
                    behavior: HitTestBehavior.opaque,
                    onTap: fromTile
                        ? () => QuizPageRoute.openFrom(context, open)
                        : open,
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );

    /// Its first frame is laid out off the screen.
    Future<void> touch(WidgetTester tester) async {
      await tester.tap(tile);
      await tester.pump();
      await tester.pump(_frame);
    }

    /// The part of the page that is uncovered, null when nothing hides it.
    Rect? window(WidgetTester tester) {
      final clip = find.byWidgetPredicate(
        (w) => w is ClipRRect && w.clipper != null,
      );
      if (clip.evaluate().isEmpty) return null;
      final widget = tester.widget<ClipRRect>(clip);
      if (widget.clipBehavior == Clip.none) return null;
      return widget.clipper!.getClip(tester.getSize(clip)).outerRect;
    }

    testWidgets('opens from what was touched and closes on it; what it shows '
        'never moves', (tester) async {
      await openHome(tester, '/quiz-recits');
      final from = tester.getRect(tile);
      await touch(tester);
      final place = tester.getRect(find.text(verse));
      var area = from.width * from.height;
      await play(tester, QuizMotion.page ~/ 2, () {
        final seen = window(tester)!;
        expect(seen.width * seen.height, greaterThanOrEqualTo(area));
        area = seen.width * seen.height;
        expect(tester.getRect(find.text(verse)), place);
      });
      expect(area, lessThan(800 * 600));
      await tester.pumpAndSettle();
      expect(window(tester), isNull);
      expect(tester.getRect(find.text(verse)), place);

      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pump();
      await play(tester, QuizMotion.pageBack - _frame * 2, () {
        expect(tester.getRect(find.text(verse)), place);
      });
      expect(window(tester)!.width, lessThan(from.width * 2));
      await tester.pumpAndSettle();
      expect(find.text(verse), findsNothing);
    });

    testWidgets(
      'a result fades in, without moving, once the page of the game is '
      'gone',
      (tester) async {
        var veiled = 0;
        await openHome(tester, RevisionEndPage.routeName);
        await touch(tester);
        final place = tester.getRect(find.text(verse));
        await play(tester, QuizMotion.page ~/ 2, () {
          expect(window(tester), isNull);
          expect(tester.getRect(find.text(verse)), place);
          // Its background hides all of the game before its texts show.
          final veil = find.descendant(
            of: find.byType(IgnorePointer),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is FadeTransition &&
                  w.child is ColoredBox &&
                  w.opacity.value < 1,
            ),
          );
          if (veil.evaluate().isNotEmpty) {
            veiled++;
            expect(opacityOf(tester, find.text(verse)), 0);
          }
        });
        expect(veiled, greaterThan(3));
        expect(opacityOf(tester, find.text(verse)), inExclusiveRange(0, 1));
        await tester.pumpAndSettle();
        expect(opacityOf(tester, find.text(verse)), 1);
      },
    );

    testWidgets('fades with « Réduire les animations »', (tester) async {
      reduce(tester);
      await openHome(tester, '/quiz-recits');
      await touch(tester);
      await play(tester, QuizMotion.page ~/ 2, () {
        expect(window(tester), isNull);
      });
      expect(opacityOf(tester, find.text(verse)), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
    });

    testWidgets('keeps the transition of the phone when nothing was touched, '
        'even after a page opened from a tile', (tester) async {
      await openHome(tester, '/quiz-recits');
      await tester.tap(tile);
      await tester.pumpAndSettle();
      final navigator = tester.state<NavigatorState>(find.byType(Navigator));
      final next =
          route(const RouteSettings(name: '/quiz-reglages'))
              as QuizPageRoute<dynamic>;
      navigator.push(next);
      await tester.pump();
      await play(tester, _frame * 4, () => expect(window(tester), isNull));
      expect(next.transitionDuration, isNot(QuizMotion.page));
      await tester.pumpAndSettle();
    });

    testWidgets('follows the back gesture of an iPhone', (tester) async {
      await openHome(tester, '/quiz-recits', platform: TargetPlatform.iOS);
      await tester.tap(tile);
      await tester.pumpAndSettle();
      final place = tester.getRect(find.text(verse));
      final finger = await tester.startGesture(const Offset(5, 300));
      await finger.moveBy(const Offset(200, 0));
      await tester.pump();
      await finger.moveBy(const Offset(200, 0));
      await tester.pump();
      expect(window(tester), isNull);
      expect(
        tester.getRect(find.text(verse)).left,
        greaterThan(place.left + 100),
      );
      await finger.up();
      await tester.pumpAndSettle();
      expect(find.text(verse), findsNothing);
      expect(tile, findsOneWidget);
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });

  group('the blocks of a page', () {
    Widget stage({bool semantics = false}) => MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(accessibleNavigation: semantics),
        child: child!,
      ),
      home: Scaffold(
        body: QuizStage.result(
          child: SizedBox(
            width: double.infinity,
            child: Column(
              children: [
                const QuizStep(order: 0, child: Text('title')),
                const QuizStep.still(order: 1, child: Text('verse')),
                QuizCount(value: 40, builder: (_, n) => Text('$n points')),
                const QuizStep(order: 5, child: Text('last')),
              ],
            ),
          ),
        ),
      ),
    );

    testWidgets('come one after the other; a verse does not move; the score '
        'goes up to its value', (tester) async {
      await tester.pumpWidget(stage());
      final place = tester.getRect(find.text('verse'));
      final start = tester.getRect(find.text('title')).top;
      final scores = <int>[];
      await play(tester, const Duration(milliseconds: 160), () {
        expect(tester.getRect(find.text('verse')), place);
        final text = tester.widget<Text>(find.textContaining('points')).data!;
        scores.add(int.parse(text.split(' ').first));
      });
      expect(tester.getRect(find.text('title')).top, lessThan(start));
      expect(
        opacityOf(tester, find.text('title')),
        greaterThan(opacityOf(tester, find.text('last'))),
      );
      expect(scores, [...scores]..sort());
      expect(scores.last, inExclusiveRange(0, 40));
      await tester.pumpAndSettle();
      expect(find.text('40 points'), findsOneWidget);
      expect(opacityOf(tester, find.text('last')), 1);
    });

    testWidgets('are all in place after a touch', (tester) async {
      await tester.pumpWidget(stage());
      await tester.pump(_frame);
      await tester.tapAt(const Offset(400, 500));
      await tester.pump();
      expect(find.text('40 points'), findsOneWidget);
      expect(opacityOf(tester, find.text('last')), 1);
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('give the right score at once to a screen reader', (
      tester,
    ) async {
      await tester.pumpWidget(stage(semantics: true));
      expect(find.text('40 points'), findsOneWidget);
      await tester.pumpAndSettle();
    });

    testWidgets('only fade with « Réduire les animations »', (tester) async {
      reduce(tester);
      await tester.pumpWidget(stage());
      expect(find.text('40 points'), findsOneWidget);
      final place = tester.getRect(find.text('title'));
      await tester.pumpAndSettle();
      expect(tester.getRect(find.text('title')), place);
      expect(opacityOf(tester, find.text('title')), 1);
    });
  });

  group('a medal', () {
    const name = 'موسى';
    Widget medal() => const MaterialApp(
      home: Scaffold(
        body: QuizStage.medal(
          sounds: null,
          child: MedalRays(
            opens: true,
            child: Center(child: MedalCoin(arabic: name, spins: true)),
          ),
        ),
      ),
    );

    testWidgets('turns twice, and its Arabic name is never seen the wrong way '
        'round', (tester) async {
      await tester.pumpWidget(medal());
      var backs = 0;
      var hidden = false;
      await play(tester, QuizMotion.medal, () {
        final text = find.text(name);
        final box = tester.renderObject<RenderBox>(text);
        final left = box.localToGlobal(Offset.zero).dx;
        if (box.localToGlobal(Offset(box.size.width, 0)).dx >= left) {
          hidden = false;
          return;
        }
        expect(opacityOf(tester, text), 0);
        if (!hidden) backs++;
        hidden = true;
      });
      expect(backs, 2);
      await tester.pumpAndSettle();
      expect(opacityOf(tester, find.text(name)), 1);
    });

    testWidgets('is there at once with « Réduire les animations »', (
      tester,
    ) async {
      reduce(tester);
      await tester.pumpWidget(medal());
      final place = tester.getRect(find.text(name));
      await play(tester, const Duration(milliseconds: 100), () {
        expect(tester.getRect(find.text(name)), place);
      });
      await tester.pumpAndSettle();
    });

    testWidgets('is still outside a new medal: the card to share', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: MedalRays(child: MedalCoin(arabic: name)),
        ),
      );
      expect(tester.hasRunningAnimations, isFalse);
    });
  });

  testWidgets('a lost heart breaks, then only its outline stays', (
    tester,
  ) async {
    const texts = QuizTexts({});
    Widget hearts(int left) => MaterialApp(
      home: ChallengeHearts(left: left, total: 3, texts: texts),
    );
    final full = find.byIcon(Icons.favorite_rounded);
    await tester.pumpWidget(hearts(3));
    expect(full, findsNWidgets(3));
    await tester.pumpWidget(hearts(2));
    await tester.pump(const Duration(milliseconds: 200));
    // Two lives left, and the two halves of the third.
    expect(full, findsNWidgets(4));
    expect(find.byIcon(Icons.favorite_border_rounded), findsOneWidget);
    await tester.pumpAndSettle();
    expect(full, findsNWidgets(2));

    reduce(tester);
    await tester.pumpWidget(hearts(1));
    await tester.pump(const Duration(milliseconds: 200));
    expect(full, findsOneWidget);
  });

  testWidgets('the square of a surah won turns over: what it was, then what '
      'it is', (tester) async {
    const stage = MaterialApp(
      home: QuizStage.result(
        child: QuizFlip(order: 0, back: Text('before'), child: Text('after')),
      ),
    );
    await tester.pumpWidget(stage);
    expect(find.text('before'), findsOneWidget);
    expect(find.text('after'), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('before'), findsNothing);
    expect(find.text('after'), findsOneWidget);

    reduce(tester);
    await tester.pumpWidget(KeyedSubtree(key: UniqueKey(), child: stage));
    expect(find.text('after'), findsOneWidget);
    await tester.pumpAndSettle();
  });

  testWidgets('a bar fills when it appears, or is there at once in a page '
      'that comes back', (tester) async {
    Widget bar(double value, {required bool fills}) => MaterialApp(
      home: QuizBar(
        key: ValueKey(fills),
        value: value,
        fills: fills,
        height: 8,
        color: Colors.green,
        track: Colors.black,
      ),
    );
    double shown() => tester
        .widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator))
        .value!;
    await tester.pumpWidget(bar(0.5, fills: true));
    expect(shown(), 0);
    await tester.pumpAndSettle();
    expect(shown(), 0.5);

    await tester.pumpWidget(bar(0.5, fills: false));
    expect(shown(), 0.5);
    await tester.pumpWidget(bar(0.8, fills: false));
    await tester.pump(const Duration(milliseconds: 100));
    expect(shown(), inExclusiveRange(0.5, 0.8));
    await tester.pumpAndSettle();
    expect(shown(), 0.8);
  });

  testWidgets('a digit typed jumps, already readable', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NumberKeypad(
            max: 114,
            hint: 'hint',
            eraseLabel: 'erase',
            submitLabel: 'submit',
            onSubmit: (_) {},
          ),
        ),
      ),
    );
    final typed = find.descendant(
      of: find.byKey(const ValueKey('number-typed')),
      matching: find.byType(Text),
    );
    await tester.tap(find.byKey(const ValueKey('digit-6')));
    await tester.pump();
    expect(tester.widget<Text>(typed).data, '6');
    final place = tester.getRect(typed);
    await tester.pump(QuizMotion.pop ~/ 2);
    expect(tester.getRect(typed).center.dy, lessThan(place.center.dy));
    await tester.pumpAndSettle();
    expect(tester.getRect(typed), place);
  });
}
