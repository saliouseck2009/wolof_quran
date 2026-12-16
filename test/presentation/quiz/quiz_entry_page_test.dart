import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/installed_quiz_content.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_content_repository.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_entry_page.dart';

final _content = InstalledQuizContent(
  contentVersion: 'v1',
  withdrawals: const {},
  packIds: const ['regles', 'textes', 'recits'],
  installedAt: DateTime.utc(2026, 12, 16),
);

class _Repository implements QuizContentRepository {
  InstalledQuizContent? installedContent;
  final List<Completer<QuizContentUpdate>> pending = [];
  void Function(int, int)? progress;

  @override
  Future<InstalledQuizContent?> installed() async => installedContent;

  @override
  Future<QuizContentUpdate> update({
    bool force = false,
    void Function(int doneBytes, int totalBytes)? onProgress,
  }) {
    progress = onProgress;
    final completer = Completer<QuizContentUpdate>();
    pending.add(completer);
    return completer.future;
  }

  @override
  Future<QuizContentUpdate?> refreshIfInstalled() async => null;

  @override
  Future<QuizContentSummary?> summary() async => null;

  void finish({bool ok = true, String? appUpdateRequired}) =>
      pending.last.complete(
        QuizContentUpdate(
          content: ok ? _content : null,
          installedNewVersion: ok,
          error: ok ? null : 'offline',
          appUpdateRequired: appUpdateRequired,
        ),
      );
}

Future<void> _pump(WidgetTester tester, _Repository repository) async {
  await tester.pumpWidget(
    MaterialApp(
      routes: {'/dest': (_) => const Scaffold(body: Text('DEST'))},
      home: QuizEntryPage(destination: '/dest', repository: repository),
    ),
  );
  await tester.pump();
}

void main() {
  testWidgets('installed content opens the quiz at once', (tester) async {
    final repository = _Repository()..installedContent = _content;

    await _pump(tester, repository);
    await tester.pumpAndSettle();

    expect(find.text('DEST'), findsOneWidget);
    // The daily check runs in the background.
    expect(repository.pending, hasLength(1));
  });

  testWidgets('openAfter opens a screen over the quiz home', (tester) async {
    final repository = _Repository()..installedContent = _content;
    await tester.pumpWidget(
      MaterialApp(
        routes: {
          '/dest': (_) => const Scaffold(body: Text('DEST')),
          '/after': (_) => const Scaffold(body: Text('AFTER')),
        },
        home: QuizEntryPage(
          destination: '/dest',
          openAfter: '/after',
          repository: repository,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AFTER'), findsOneWidget);
    Navigator.of(tester.element(find.text('AFTER'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('DEST'), findsOneWidget);
  });

  testWidgets('FunContenuPrep: progress, then « Commencer »', (tester) async {
    final repository = _Repository();
    await _pump(tester, repository);

    expect(find.text('Je prépare tes questions…'), findsOneWidget);
    expect(find.text('Commencer · bientôt prêt'), findsOneWidget);
    repository.progress!(30000, 67000);
    await tester.pump();
    expect(find.text('0 / 0,1 Mo'), findsOneWidget);

    repository.finish();
    await tester.pump();
    await tester.tap(find.text('Commencer'));
    await tester.pumpAndSettle();

    expect(find.text('DEST'), findsOneWidget);
  });

  testWidgets('FunContenuHorsLigne, then « Réessayer » works', (tester) async {
    final repository = _Repository();
    await _pump(tester, repository);
    repository.finish(ok: false);
    await tester.pump();

    expect(
      find.text('Il me faut une connexion, juste une fois'),
      findsOneWidget,
    );
    expect(find.text('Pas de connexion pour l’instant'), findsOneWidget);
    expect(find.text('Retour à la lecture'), findsOneWidget);

    await tester.tap(find.text('Réessayer'));
    await tester.pump();
    expect(find.text('Je prépare tes questions…'), findsOneWidget);
    repository.finish();
    await tester.pump();
    expect(find.text('Commencer'), findsOneWidget);
  });

  testWidgets('content that needs a newer app', (tester) async {
    final repository = _Repository();
    await _pump(tester, repository);
    repository.finish(ok: false, appUpdateRequired: '1.6.0');
    await tester.pump();

    expect(
      find.text('Une mise à jour de l’app est nécessaire'),
      findsOneWidget,
    );
    expect(find.textContaining('la version 1.6.0'), findsOneWidget);
    expect(find.text('Mettre à jour l’app'), findsOneWidget);
  });

  testWidgets('no text cut at 320 wide with a large font', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _Repository();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(
          size: Size(320, 640),
          textScaler: TextScaler.linear(2),
        ),
        child: MaterialApp(
          home: QuizEntryPage(destination: '/dest', repository: repository),
        ),
      ),
    );
    await tester.pump();
    repository.finish(ok: false);
    await tester.pump();

    expect(tester.takeException(), isNull);
  });

  test('megabytes as the mockup writes them', () {
    expect(formatQuizMegabytes(0), '0');
    expect(formatQuizMegabytes(20000), '0,1');
    expect(formatQuizMegabytes(67000), '0,1');
    expect(formatQuizMegabytes(150000), '0,2');
    expect(formatQuizMegabytes(1840295), '1,8');
    expect(formatQuizMegabytes(2000000), '2');
    expect(formatQuizMegabytes(30000, atLeastATenth: false), '0');
    expect(formatQuizMegabytes(190000, atLeastATenth: false), '0,1');
  });
}
