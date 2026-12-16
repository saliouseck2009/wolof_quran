import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wolof_quran/core/quiz/quiz_config.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_exception.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_installer.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_source.dart';
import 'package:wolof_quran/data/datasources/quiz/quiz_content_store.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_features.dart';

/// The content built in the repository, as the app receives it.
final _dist = Directory('docs/quiz/dist');

Map<String, dynamic> _distManifest() =>
    jsonDecode(File(p.join(_dist.path, 'manifest.json')).readAsStringSync())
        as Map<String, dynamic>;

/// Reads `docs/quiz/dist/`, with paths that can be replaced or made to fail.
class _Source implements QuizContentSource {
  final _files = FileQuizContentSource(_dist);
  final Map<String, List<int>> overrides = {};
  bool offline = false;
  final List<String> reads = [];

  @override
  Future<List<int>> read(String relativePath) {
    reads.add(relativePath);
    if (offline) {
      throw const QuizContentException('offline');
    }
    final override = overrides[relativePath];
    if (override != null) return Future.value(override);
    return _files.read(relativePath);
  }

  void setManifest(Map<String, dynamic> manifest) =>
      overrides['manifest.json'] = utf8.encode(jsonEncode(manifest));
}

void main() {
  late Directory root;
  late QuizContentStore store;
  late _Source source;
  late QuizContentInstaller installer;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('quiz_content_test');
    store = QuizContentStore(() async => Directory(p.join(root.path, 'quiz')));
    source = _Source();
    installer = QuizContentInstaller(
      source: source,
      store: store,
      packIds: QuizFeatures.requiredPackIds(),
      now: () => DateTime.utc(2026, 12, 15, 10),
    );
  });

  tearDown(() => root.delete(recursive: true));

  final version = _distManifest()['version_contenu'] as String;

  test('installs the prototype packs from the manifest, verified', () async {
    final (content, isNew) = await installer.install();

    expect(isNew, isTrue);
    expect(content.contentVersion, version);
    expect(content.packIds, ['regles', 'textes', 'recits']);
    expect(content.withdrawals, contains('musa-MS13-v2'));
    expect(content.withdrawals, hasLength(5));
    expect(await store.readCurrent(), content);

    final manifest = _distManifest();
    for (final pack in manifest['packs'] as List) {
      final id = pack['id'] as String;
      final file = await store.packFile(version, id);
      if (QuizFeatures.requiredPackIds().contains(id)) {
        expect(
          sha256.convert(await file.readAsBytes()).toString(),
          pack['sha256_json'],
        );
      } else {
        // Only the prototype packs are downloaded (not the 1.8 MB epreuve).
        expect(await file.exists(), isFalse, reason: id);
        expect(source.reads, isNot(contains(pack['fichier'])));
      }
    }
    // No temporary file left behind.
    final names = Directory(
      p.join(root.path, 'quiz', version),
    ).listSync().map((e) => p.basename(e.path));
    expect(
      names,
      unorderedEquals(['regles.json', 'textes.json', 'recits.json']),
    );
  });

  test('does not download again an installed version', () async {
    await installer.install();
    source.reads.clear();

    final (_, isNew) = await installer.install();

    expect(isNew, isFalse);
    expect(source.reads, ['manifest.json']);
  });

  test('rejects a wrong SHA-256 and keeps the previous version', () async {
    final (previous, _) = await installer.install();

    final manifest = _distManifest()..['version_contenu'] = 'next-version';
    final packs = manifest['packs'] as List;
    final recits = packs.firstWhere((pack) => pack['id'] == 'recits') as Map;
    recits['sha256_json'] = '0' * 64;
    source.setManifest(manifest);

    await expectLater(
      installer.install(),
      throwsA(
        isA<QuizContentException>().having(
          (e) => e.message,
          'message',
          contains('SHA-256 mismatch'),
        ),
      ),
    );
    expect(await store.readCurrent(), previous);
    // The partial new version is removed.
    expect(
      Directory(p.join(root.path, 'quiz', 'next-version')).existsSync(),
      isFalse,
    );
  });

  test('accepts a pack the host already decompressed', () async {
    final manifest = _distManifest();
    final recits =
        (manifest['packs'] as List).firstWhere((pack) => pack['id'] == 'recits')
            as Map;
    final gz = File(p.join(_dist.path, recits['fichier'] as String));
    source.overrides[recits['fichier'] as String] = gzip.decode(
      gz.readAsBytesSync(),
    );

    final (content, _) = await installer.install();

    expect(content.contentVersion, version);
  });

  test('rejects a corrupted archive', () async {
    final recitsFile =
        ((_distManifest()['packs'] as List).firstWhere(
                  (pack) => pack['id'] == 'recits',
                )
                as Map)['fichier']
            as String;
    source.overrides[recitsFile] = [0x1f, 0x8b, 1, 2, 3];

    await expectLater(
      installer.install(),
      throwsA(isA<QuizContentException>()),
    );
    expect(await store.readCurrent(), isNull);
  });

  test('fails offline without touching the installed version', () async {
    final (previous, _) = await installer.install();
    source.offline = true;

    await expectLater(
      installer.install(),
      throwsA(isA<QuizContentException>()),
    );
    expect(await store.readCurrent(), previous);
  });

  test('rejects an unknown manifest schema', () async {
    source.setManifest(_distManifest()..['schema'] = 2);

    await expectLater(
      installer.install(),
      throwsA(
        isA<QuizContentException>().having(
          (e) => e.message,
          'message',
          contains('schema'),
        ),
      ),
    );
  });

  test('rejects a manifest that misses a required pack', () async {
    final manifest = _distManifest();
    (manifest['packs'] as List).removeWhere((pack) => pack['id'] == 'textes');
    source.setManifest(manifest);

    await expectLater(
      installer.install(),
      throwsA(isA<QuizContentException>()),
    );
  });

  test('a newer version replaces the old one and its folder', () async {
    await installer.install();
    source.setManifest(_distManifest()..['version_contenu'] = 'next-version');

    final (content, isNew) = await installer.install();

    expect(isNew, isTrue);
    expect(content.contentVersion, 'next-version');
    expect((await store.readCurrent())?.contentVersion, 'next-version');
    expect(Directory(p.join(root.path, 'quiz', version)).existsSync(), isFalse);
  });

  group('QuizContentStore.readCurrent', () {
    test('ignores a corrupted pointer', () async {
      await installer.install();
      File(p.join(root.path, 'quiz', 'current.json')).writeAsStringSync('{');

      expect(await store.readCurrent(), isNull);
    });

    test('ignores a pointer whose pack is missing', () async {
      await installer.install();
      (await store.packFile(version, 'recits')).deleteSync();

      expect(await store.readCurrent(), isNull);
    });
  });

  group('HttpQuizContentSource', () {
    test('reads bytes under the base URL', () async {
      final adapter = _FakeAdapter((options) {
        expect(
          options.uri.toString(),
          'https://example.test/content/packs/x.json.gz',
        );
        return ResponseBody.fromBytes([1, 2, 3], 200);
      });
      final source = HttpQuizContentSource(
        dio: Dio()..httpClientAdapter = adapter,
        baseUrl: 'https://example.test/content',
      );

      expect(await source.read('packs/x.json.gz'), [1, 2, 3]);
    });

    test('turns an HTTP error into a QuizContentException', () async {
      final source = HttpQuizContentSource(
        dio: Dio()
          ..httpClientAdapter = _FakeAdapter(
            (_) => ResponseBody.fromString('not found', 404),
          ),
        baseUrl: 'https://example.test/',
      );

      await expectLater(
        source.read('manifest.json'),
        throwsA(isA<QuizContentException>()),
      );
    });

    test('the default URL is the hosted content repository', () {
      expect(
        quizContentBaseUrl,
        'https://raw.githubusercontent.com/saliouseck2009/wolof_quran_content/main/',
      );
    });
  });
}

class _FakeAdapter implements HttpClientAdapter {
  final ResponseBody Function(RequestOptions options) _respond;

  _FakeAdapter(this._respond);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async => _respond(options);

  @override
  void close({bool force = false}) {}
}
