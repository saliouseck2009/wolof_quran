import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:wolof_quran/core/quiz/quiz_config.dart';
import 'package:wolof_quran/data/datasources/quiz/installed_pack_loader.dart';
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
class _Source extends QuizContentSource {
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

  /// Validator served with the manifest; a read that sends it back gets a
  /// "not modified" answer.
  String? manifestEtag;

  @override
  Future<QuizContentResponse> readIfChanged(
    String relativePath, {
    String? etag,
  }) async {
    if (relativePath == 'manifest.json' &&
        manifestEtag != null &&
        etag == manifestEtag) {
      reads.add('$relativePath (304)');
      if (offline) throw const QuizContentException('offline');
      return QuizContentResponse.notModified(etag: etag);
    }
    return QuizContentResponse(await read(relativePath), etag: manifestEtag);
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
    expect(content.packIds, [
      'regles',
      'textes',
      'recits',
      'epreuve',
      'devine',
      'audio',
      'sourates',
      'memorisation',
      'rappels',
      'invocations',
    ]);
    expect(content.withdrawals, contains('musa-MS13-v2'));
    expect(content.withdrawals, hasLength(11));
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
        // Only packs required by the app are downloaded.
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
      unorderedEquals([
        'regles.json',
        'textes.json',
        'recits.json',
        'epreuve.json',
        'devine.json',
        'audio.json',
        'sourates.json',
        'memorisation.json',
        'rappels.json',
        'invocations.json',
      ]),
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

  test('a newer version replaces the old one; its folder goes at the next '
      'check, once no page reads it', () async {
    await installer.install();
    source.setManifest(_distManifest()..['version_contenu'] = 'next-version');

    final (content, isNew) = await installer.install();

    expect(isNew, isTrue);
    expect(content.contentVersion, 'next-version');
    expect((await store.readCurrent())?.contentVersion, 'next-version');
    final old = Directory(p.join(root.path, 'quiz', version));
    expect(old.existsSync(), isTrue);

    await installer.install();
    expect(old.existsSync(), isFalse);
    expect((await store.readCurrent())?.contentVersion, 'next-version');
  });

  test('an unchanged manifest (304) also removes the old folder', () async {
    await installer.install();
    source
      ..setManifest(_distManifest()..['version_contenu'] = 'next-version')
      ..manifestEtag = '"v2"';
    await installer.installIfChanged();

    await installer.installIfChanged(etag: '"v2"');

    expect(Directory(p.join(root.path, 'quiz', version)).existsSync(), isFalse);
    expect((await store.readCurrent())?.contentVersion, 'next-version');
  });

  test('a page reading a pack finishes while a new version arrives', () async {
    await installer.install();
    final asked = Completer<void>();
    final language = Completer<String>();
    final loader = InstalledPackLoader(
      store,
      'recits',
      (json, content, _) => content.contentVersion,
      language: () {
        if (!asked.isCompleted) asked.complete();
        return language.future;
      },
    );
    final reading = loader.load();
    await asked.future;
    source.setManifest(_distManifest()..['version_contenu'] = 'next-version');
    await installer.install();
    language.complete('fr');

    expect(await reading, version);
    expect(await loader.load(), 'next-version');
  });

  group('update of installed content (V1)', () {
    test('an unchanged manifest (304) reads nothing else', () async {
      source.manifestEtag = '"v1"';
      final first = await installer.installIfChanged();
      expect(first.etag, '"v1"');
      source.reads.clear();

      final second = await installer.installIfChanged(etag: '"v1"');

      expect(second.installedNewVersion, isFalse);
      expect(second.content, first.content);
      expect(source.reads, ['manifest.json (304)']);
    });

    test('the validator is not sent when a required pack is missing', () async {
      source.manifestEtag = '"v1"';
      await installer.installIfChanged();
      (await store.packFile(version, 'textes')).deleteSync();
      source.reads.clear();

      final result = await installer.installIfChanged(etag: '"v1"');

      expect(source.reads.first, 'manifest.json');
      expect(result.content.packIds, contains('textes'));
      expect(await store.readCurrent(), isNotNull);
    });

    test(
      'a new version reuses the packs whose SHA-256 did not change',
      () async {
        await installer.install();
        final manifest = _distManifest()..['version_contenu'] = 'next-version';
        source.setManifest(manifest);
        source.reads.clear();

        final (content, isNew) = await installer.install();

        expect(isNew, isTrue);
        expect(source.reads, ['manifest.json']);
        expect(content.packHashes.keys, [
          'regles',
          'textes',
          'recits',
          'epreuve',
          'devine',
          'audio',
          'sourates',
          'memorisation',
          'rappels',
          'invocations',
        ]);
        for (final id in content.packIds) {
          expect(
            await (await store.packFile('next-version', id)).exists(),
            isTrue,
          );
        }
      },
    );

    test('only the changed pack is downloaded', () async {
      await installer.install();
      final manifest = _distManifest()..['version_contenu'] = 'next-version';
      final textes =
          (manifest['packs'] as List).firstWhere(
                (pack) => pack['id'] == 'textes',
              )
              as Map;
      final json =
          jsonDecode(
                utf8.decode(
                  gzip.decode(
                    File(
                      p.join(_dist.path, textes['fichier'] as String),
                    ).readAsBytesSync(),
                  ),
                ),
              )
              as Map<String, dynamic>;
      (json['question'] as Map)['bravo'] = 'Bravo !!';
      final bytes = utf8.encode(jsonEncode(json));
      textes['fichier'] = 'packs/textes-new.json.gz';
      textes['sha256_json'] = sha256.convert(bytes).toString();
      source.overrides['packs/textes-new.json.gz'] = gzip.encode(bytes);
      source.setManifest(manifest);
      source.reads.clear();

      await installer.install();

      expect(source.reads, ['manifest.json', 'packs/textes-new.json.gz']);
      final installed = await store.readPack('next-version', 'textes');
      expect((installed['question'] as Map)['bravo'], 'Bravo !!');
    });

    test('a damaged installed pack is downloaded instead of copied', () async {
      await installer.install();
      (await store.packFile(version, 'recits')).writeAsStringSync('{}');
      source.setManifest(_distManifest()..['version_contenu'] = 'next-version');

      final (content, _) = await installer.install();

      final recits = await store.readPack(content.contentVersion, 'recits');
      expect((recits['questions'] as List), hasLength(280));
    });

    group('app_version_min', () {
      QuizContentInstaller withApp(String version) => QuizContentInstaller(
        source: source,
        store: store,
        packIds: QuizFeatures.requiredPackIds(),
        appVersion: () async => version,
      );

      test('a newer minimum keeps the installed content', () async {
        final (previous, _) = await installer.install();
        source.setManifest(
          _distManifest()
            ..['version_contenu'] = 'next-version'
            ..['app_version_min'] = '1.5.0',
        );
        source.reads.clear();

        await expectLater(
          withApp('1.4.1+18').installIfChanged(),
          throwsA(
            isA<QuizAppUpdateRequired>()
                .having((e) => e.minVersion, 'min', '1.5.0')
                .having((e) => e.appVersion, 'app', '1.4.1+18'),
          ),
        );
        expect(source.reads, ['manifest.json']);
        expect(await store.readCurrent(), previous);
      });

      test('the same or an older minimum installs', () async {
        source.setManifest(_distManifest()..['app_version_min'] = '1.5.0');
        expect(
          (await withApp('1.5.0+19').installIfChanged()).content,
          isNotNull,
        );
      });

      test('an unknown app version never blocks', () async {
        source.setManifest(_distManifest()..['app_version_min'] = '9.0.0');
        expect((await withApp('--').installIfChanged()).content, isNotNull);
      });
    });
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

    test('sends the validator and reads a 304 as not modified', () async {
      final source = HttpQuizContentSource(
        dio: Dio()
          ..httpClientAdapter = _FakeAdapter((options) {
            if (options.headers['If-None-Match'] == '"abc"') {
              return ResponseBody.fromBytes([], 304);
            }
            return ResponseBody.fromBytes(
              [7],
              200,
              headers: {
                'etag': ['"abc"'],
              },
            );
          }),
        baseUrl: 'https://example.test/',
      );

      final first = await source.readIfChanged('manifest.json');
      expect(first.bytes, [7]);
      expect(first.etag, '"abc"');
      final second = await source.readIfChanged('manifest.json', etag: '"abc"');
      expect(second.notModified, isTrue);
      expect(second.etag, '"abc"');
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
