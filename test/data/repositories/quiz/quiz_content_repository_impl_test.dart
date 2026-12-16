import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wolof_quran/domain/entities/quiz/quiz_features.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_exception.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_installer.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_source.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_store.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_content_repository_impl.dart';
import 'package:wolof_quran/domain/usecases/quiz/prepare_quiz_content_usecase.dart';

String _distVersion() =>
    (jsonDecode(File('docs/quiz/dist/manifest.json').readAsStringSync())
            as Map)['version_contenu']
        as String;

class _SwitchableSource implements QuizContentSource {
  final _files = FileQuizContentSource(Directory('docs/quiz/dist'));
  bool offline = false;

  @override
  Future<List<int>> read(String relativePath) {
    if (offline) throw const QuizContentException('offline');
    return _files.read(relativePath);
  }
}

void main() {
  late Directory root;
  late _SwitchableSource source;
  late QuizContentRepositoryImpl repository;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('quiz_repo_test');
    final store = QuizContentStore(
      () async => Directory(p.join(root.path, 'quiz')),
    );
    source = _SwitchableSource();
    repository = QuizContentRepositoryImpl(
      installer: QuizContentInstaller(
        source: source,
        store: store,
        packIds: QuizFeatures.requiredPackIds(),
      ),
      store: store,
    );
  });

  tearDown(() => root.delete(recursive: true));

  test('summarises the installed recits pack', () async {
    final readiness = await PrepareQuizContentUseCase(repository)();

    expect(readiness.updateError, isNull);
    expect(readiness.installedNewVersion, isTrue);
    final summary = readiness.summary!;
    expect(summary.contentVersion, _distVersion());
    expect(summary.recitCount, 18);
    expect(summary.mancheCount, 33);
    expect(summary.questionCount, 280);
    expect(summary.usableQuestionCount, 275);
  });

  test('first launch offline: no content, the error is reported', () async {
    source.offline = true;

    final readiness = await PrepareQuizContentUseCase(repository)();

    expect(readiness.summary, isNull);
    expect(readiness.updateError, contains('offline'));
  });

  test('offline after an install: the installed content is read', () async {
    await repository.update();
    source.offline = true;

    final readiness = await PrepareQuizContentUseCase(repository)();

    expect(readiness.summary?.questionCount, 280);
    expect(readiness.installedNewVersion, isFalse);
    expect(readiness.updateError, contains('offline'));
  });
}
