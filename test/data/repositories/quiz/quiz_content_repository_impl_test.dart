import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wolof_quran/core/reading/local_date.dart';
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

class _SwitchableSource extends QuizContentSource {
  final _files = FileQuizContentSource(Directory('docs/quiz/dist'));
  bool offline = false;
  List<int>? manifest;
  final List<String> reads = [];
  final List<String?> sentEtags = [];

  @override
  Future<List<int>> read(String relativePath) {
    reads.add(relativePath);
    if (offline) throw const QuizContentException('offline');
    if (relativePath == 'manifest.json' && manifest != null) {
      return Future.value(manifest);
    }
    return _files.read(relativePath);
  }

  @override
  Future<QuizContentResponse> readIfChanged(
    String relativePath, {
    String? etag,
  }) async {
    if (relativePath == 'manifest.json') sentEtags.add(etag);
    return QuizContentResponse(await read(relativePath), etag: '"e1"');
  }

  void setManifest(Map<String, dynamic> json) =>
      manifest = utf8.encode(jsonEncode(json));
}

Map<String, dynamic> _distManifest() =>
    jsonDecode(File('docs/quiz/dist/manifest.json').readAsStringSync())
        as Map<String, dynamic>;

void main() {
  late Directory root;
  late _SwitchableSource source;
  late QuizContentStore store;
  late QuizContentRepositoryImpl repository;
  var today = LocalDate(2026, 12, 16);
  var appVersion = '1.5.0+19';

  setUp(() async {
    root = await Directory.systemTemp.createTemp('quiz_repo_test');
    store = QuizContentStore(() async => Directory(p.join(root.path, 'quiz')));
    source = _SwitchableSource();
    today = LocalDate(2026, 12, 16);
    appVersion = '1.5.0+19';
    repository = QuizContentRepositoryImpl(
      installer: QuizContentInstaller(
        source: source,
        store: store,
        packIds: QuizFeatures.requiredPackIds(),
        appVersion: () async => appVersion,
      ),
      store: store,
      today: () => today,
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
    today = today.addDays(1);

    final readiness = await PrepareQuizContentUseCase(repository)();

    expect(readiness.summary?.questionCount, 280);
    expect(readiness.installedNewVersion, isFalse);
    expect(readiness.updateError, contains('offline'));
  });

  group('daily check (V1)', () {
    test('checks at most once a day once content is installed', () async {
      await repository.update();
      source.reads.clear();

      final again = await repository.update();

      expect(again.skipped, isTrue);
      expect(again.content, isNotNull);
      expect(source.reads, isEmpty);

      today = today.addDays(1);
      final tomorrow = await repository.update();
      expect(tomorrow.skipped, isFalse);
      expect(source.reads, ['manifest.json']);
      // The validator of the first check is sent back.
      expect(source.sentEtags, [null, '"e1"']);
    });

    test('force reads the manifest the same day', () async {
      await repository.update();
      source.reads.clear();

      await repository.update(force: true);

      expect(source.reads, ['manifest.json']);
    });

    test('a failed check is tried again at the next opening', () async {
      await repository.update();
      today = today.addDays(1);
      source.offline = true;
      expect((await repository.update()).error, contains('offline'));

      source.offline = false;
      source.reads.clear();
      final retry = await repository.update();
      expect(retry.skipped, isFalse);
      expect(source.reads, ['manifest.json']);
    });

    test('without installed content it always tries', () async {
      source.offline = true;
      await repository.update();
      source.offline = false;

      final second = await repository.update();

      expect(second.skipped, isFalse);
      expect(second.content, isNotNull);
    });

    test('two calls at once share one check', () async {
      final results = await Future.wait([
        repository.update(),
        repository.update(),
      ]);

      expect(results[0], results[1]);
      expect(source.reads.where((r) => r == 'manifest.json'), hasLength(1));
    });

    test('a content that needs a newer app keeps the installed one', () async {
      final installed = (await repository.update()).content;
      source.setManifest(
        _distManifest()
          ..['version_contenu'] = 'next-version'
          ..['app_version_min'] = '1.6.0',
      );
      today = today.addDays(1);

      final update = await repository.update();

      expect(update.appUpdateRequired, '1.6.0');
      expect(update.content, installed);
      // Remembered for the rest of the day without reading again.
      source.reads.clear();
      final again = await repository.update();
      expect(again.skipped, isTrue);
      expect(again.appUpdateRequired, '1.6.0');
      expect(source.reads, isEmpty);

      // The app is updated: the next day installs the new content.
      appVersion = '1.6.0+20';
      today = today.addDays(1);
      final after = await repository.update();
      expect(after.appUpdateRequired, isNull);
      expect(after.content?.contentVersion, 'next-version');
    });

    test('first launch with content that needs a newer app', () async {
      source.setManifest(_distManifest()..['app_version_min'] = '2.0.0');

      final update = await repository.update();

      expect(update.content, isNull);
      expect(update.appUpdateRequired, '2.0.0');
    });

    test('the launch refresh does nothing before the quiz is opened', () async {
      expect(await repository.refreshIfInstalled(), isNull);
      expect(source.reads, isEmpty);

      await repository.update();
      today = today.addDays(1);
      source.reads.clear();
      expect(await repository.refreshIfInstalled(), isNotNull);
      expect(source.reads, ['manifest.json']);
    });
  });
}
