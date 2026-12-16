import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/installed_quiz_content.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_content_repository.dart';
import 'package:wolof_quran/domain/usecases/quiz/prepare_quiz_content_usecase.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_prototype_page.dart';

const _summary = QuizContentSummary(
  contentVersion: '20261215-291898ac',
  recitCount: 18,
  mancheCount: 33,
  questionCount: 280,
  usableQuestionCount: 275,
);

class _FakeRepository implements QuizContentRepository {
  QuizContentSummary? installedSummary;
  String? error;
  int updates = 0;

  _FakeRepository({this.installedSummary, this.error});

  @override
  Future<QuizContentUpdate> update({
    bool force = false,
    void Function(int doneBytes, int totalBytes)? onProgress,
  }) async {
    updates++;
    return QuizContentUpdate(
      content: null,
      installedNewVersion: error == null,
      error: error,
    );
  }

  @override
  Future<QuizContentUpdate?> refreshIfInstalled() async => null;

  @override
  Future<InstalledQuizContent?> installed() async => null;

  @override
  Future<QuizContentSummary?> summary() async => installedSummary;
}

Future<void> _pump(WidgetTester tester, _FakeRepository repository) async {
  await tester.pumpWidget(
    MaterialApp(
      home: QuizPrototypePage(
        prepareContent: PrepareQuizContentUseCase(repository),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the version and counts of the downloaded content', (
    tester,
  ) async {
    await _pump(tester, _FakeRepository(installedSummary: _summary));

    expect(find.text('20261215-291898ac'), findsOneWidget);
    expect(find.text('18'), findsOneWidget);
    expect(find.text('33'), findsOneWidget);
    expect(find.text('280 (275 usable)'), findsOneWidget);
    expect(find.text('downloaded now'), findsOneWidget);
    expect(find.textContaining('Update failed'), findsNothing);
  });

  testWidgets('offline with installed content: same counts, offline copy', (
    tester,
  ) async {
    await _pump(
      tester,
      _FakeRepository(installedSummary: _summary, error: 'offline'),
    );

    expect(find.text('20261215-291898ac'), findsOneWidget);
    expect(find.text('installed (offline copy)'), findsOneWidget);
    expect(find.text('Update failed: offline'), findsOneWidget);
  });

  testWidgets('first launch offline: shows the error', (tester) async {
    await _pump(tester, _FakeRepository(error: 'offline'));

    expect(find.text('No content installed.'), findsOneWidget);
    expect(find.text('Update failed: offline'), findsOneWidget);
  });

  testWidgets('the refresh button checks for an update again', (tester) async {
    final repository = _FakeRepository(installedSummary: _summary);
    await _pump(tester, repository);

    await tester.tap(find.text('Check for an update'));
    await tester.pumpAndSettle();

    expect(repository.updates, 2);
  });
}
