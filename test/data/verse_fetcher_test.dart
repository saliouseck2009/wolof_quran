import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/core/services/audio_network.dart';
import 'package:wolof_quran/data/datasources/surah_files_store.dart';
import 'package:wolof_quran/data/datasources/verse_archive_data_source.dart';
import 'package:wolof_quran/data/datasources/verse_fetcher.dart';
import 'package:wolof_quran/domain/entities/arriving_audio.dart';

import '../support/fake_mp3.dart';

Uint8List _verse(int ayah, {int seed = 0, int frames = 20}) =>
    Uint8List.sublistView(
      fakeMp3(frames: frames, borrowed: 0, seed: 1 + seed + ayah),
      fakeMp3FrameSize,
    );

String _name(int surah, int ayah) => SurahFilesStore.fileName(surah, ayah);

Uint8List _zip(
  int surah, {
  bool isStored = true,
  bool isShuffled = false,
  int seed = 0,
  int frames = 20,
  int first = 0,
  String Function(int ayah)? nameOf,
  Set<int> changed = const {},
}) {
  final archive = Archive();
  final ayahs = [
    for (var ayah = first; ayah <= quran.getVerseCount(surah); ayah++) ayah,
  ];
  if (isShuffled) {
    ayahs.sort((a, b) => (a * 7 % 11).compareTo(b * 7 % 11));
  }
  archive.addFile(ArchiveFile('__MACOSX/._${_name(surah, 1)}', 3, [1, 2, 3]));
  for (final ayah in ayahs) {
    final bytes = _verse(
      ayah,
      seed: changed.contains(ayah) ? 5000 : seed,
      frames: frames,
    );
    final file = ArchiveFile(
      nameOf?.call(ayah) ?? 'folder/${_name(surah, ayah)}',
      bytes.length,
      bytes,
    );
    if (isStored) file.compression = CompressionType.none;
    archive.addFile(file);
  }
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

/// A site that gives parts of files, with the faults the tests ask for.
class _Site {
  late final HttpServer _server;
  final Map<String, Uint8List> files = {};
  final List<String> requests = [];
  int sent = 0;
  bool givesParts = true;
  bool isDown = false;

  /// The links lead to an address that ends after this many requests.
  bool isRedirected = false;
  int linkLife = 1 << 30;
  int _link = 0;
  int _uses = 0;

  /// Each answer stops after this many bytes.
  int? cutAfter;

  /// Kept waiting while not completed.
  Completer<void>? held;

  /// What to do to the bytes before they leave.
  Uint8List Function(Uint8List bytes, int start)? damage;

  Future<void> open() async {
    _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _server.listen((request) => unawaited(_answer(request)));
  }

  Future<void> close() => _server.close(force: true);

  String urlOf(String name) => 'http://127.0.0.1:${_server.port}/$name';

  Future<void> _answer(HttpRequest request) async {
    final response = request.response;
    try {
      final range = request.headers.value('range');
      var name = request.uri.pathSegments.last;
      if (isRedirected && !request.uri.path.startsWith('/link')) {
        _link++;
        _uses = 0;
        response.statusCode = 302;
        response.headers.set('location', '/link$_link/$name');
        return await response.close();
      }
      if (isRedirected &&
          (request.uri.pathSegments.first != 'link$_link' ||
              ++_uses > linkLife)) {
        response.statusCode = 403;
        return await response.close();
      }
      requests.add('$name ${range ?? 'whole'}');
      await held?.future;
      if (isDown) {
        response.statusCode = 503;
        return await response.close();
      }
      final file = files[name];
      if (file == null) {
        response.statusCode = 404;
        return await response.close();
      }
      if (range == null || !givesParts) {
        response.headers.contentLength = file.length;
        for (var i = 0; i < file.length; i += 4096) {
          final end = i + 4096 < file.length ? i + 4096 : file.length;
          response.add(Uint8List.sublistView(file, i, end));
          await response.flush();
          sent += end - i;
        }
        return await response.close();
      }
      final [start, end] = range
          .split('=')
          .last
          .split('-')
          .map(int.parse)
          .toList();
      if (start >= file.length) {
        response.statusCode = 416;
        return await response.close();
      }
      final last = end >= file.length ? file.length - 1 : end;
      var bytes = Uint8List.fromList(file.sublist(start, last + 1));
      bytes = damage?.call(bytes, start) ?? bytes;
      response
        ..statusCode = 206
        ..headers.set('content-range', 'bytes $start-$last/${file.length}')
        ..headers.contentLength = bytes.length;
      final cut = cutAfter;
      if (cut != null && bytes.length > cut) {
        final socket = await response.detachSocket();
        socket.add(Uint8List.sublistView(bytes, 0, cut));
        await socket.flush();
        socket.destroy();
        return;
      }
      sent += bytes.length;
      response.add(bytes);
      await response.close();
    } on Exception {
      // The app hung up.
    }
  }
}

class _Network implements AudioNetwork {
  NetworkKind kind = NetworkKind.wifi;
  final _changes = StreamController<NetworkKind>.broadcast(sync: true);

  @override
  Future<NetworkKind> current() async => kind;

  @override
  Stream<NetworkKind> get changes => _changes.stream;

  void become(NetworkKind next) => _changes.add(kind = next);
}

void main() {
  late Directory root;
  late _Site site;
  late _Network network;
  late SurahFilesStore store;
  late VerseFetcher fetcher;
  var isMobileAllowed = false;
  var downloaded = <String>{};
  var versions = <String, int>{};
  var knownBytes = <String, int>{};
  var separate = <String>{};

  String folderOf(String id, int surah) =>
      p.join(root.path, 'audio', id, '$surah'.padLeft(3, '0'));

  /// The app launched again over the same files.
  void launch() {
    store = SurahFilesStore((id, surah) async => folderOf(id, surah));
    fetcher = VerseFetcher(
      archives: VerseArchiveDataSource(Dio()),
      store: store,
      network: network,
      temporary: () async => root,
      isMobileDataAllowed: () => isMobileAllowed,
      keepersOf: (id, surah) async => downloaded.contains(id) ? {id} : {},
      addressOf: (id, surah) async => (
        url: site.urlOf('$id-$surah.${separate.contains(id) ? 'json' : 'zip'}'),
        bytes: knownBytes['$id-$surah.zip'],
        version: versions[id],
        verseUrl: separate.contains(id)
            ? site.urlOf('$id-{surah}-{ayah}.mp3')
            : null,
        verses: null,
      ),
      retryDelays: const [Duration(milliseconds: 20)],
    );
  }

  setUp(() async {
    root = Directory.systemTemp.createTempSync('verse_fetcher');
    network = _Network();
    isMobileAllowed = false;
    versions = {};
    downloaded = {};
    knownBytes = {};
    separate = {};
    site = _Site();
    await site.open();
    launch();
  });

  tearDown(() async {
    await fetcher.dispose();
    await site.close();
    await Future<void>.delayed(const Duration(milliseconds: 20));
    root.deleteSync(recursive: true);
  });

  Set<int> onPhone(String id, int surah) => {
    for (final file in Directory(folderOf(id, surah)).listSync())
      ?SurahFilesStore.ayahOf(p.basename(file.path)),
  };

  Future<void> until(FutureOr<bool> Function() condition) async {
    for (var i = 0; i < 400; i++) {
      if (await condition()) return;
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    fail('Never happened');
  }

  Future<VerseRequest> fetch(
    int surah, {
    List<String> archives = const ['a'],
    Set<int>? ayahs,
    int from = 0,
  }) async {
    final request = await fetcher.open(
      surah: surah,
      archives: archives,
      ayahs: ayahs,
      from: from,
    );
    fetcher.start(request);
    return request;
  }

  void expectVerse(int surah, int ayah, {int seed = 0, String id = 'a'}) =>
      expect(
        File(p.join(folderOf(id, surah), _name(surah, ayah))).readAsBytesSync(),
        _verse(ayah, seed: seed),
        reason: '$surah:$ayah',
      );

  group('verses read inside an archive', () {
    for (final (what, isStored, isShuffled) in const [
      ('stored in order', true, false),
      ('compressed, in no order', false, true),
    ]) {
      test('$what, are the original ones', () async {
        site.files['a-112.zip'] = _zip(
          112,
          isStored: isStored,
          isShuffled: isShuffled,
        );
        await (await fetch(112)).done;
        for (var ayah = 0; ayah <= 4; ayah++) {
          expectVerse(112, ayah);
        }
        final manifest = (await store.read('a', 112))!;
        expect(manifest.isComplete, isTrue);
        expect(manifest.expected, {0, 1, 2, 3, 4});
        expect(manifest.keepFor, isEmpty);
        expect(manifest.verses[1]!.milliseconds, closeTo(520, 60));
      });
    }

    test('one verse alone downloads neither the others nor much', () async {
      final zip = site.files['a-55.zip'] = _zip(55, frames: 400);
      final request = await fetch(55, ayahs: {30}, from: 30);
      await request.done;
      expect(onPhone('a', 55), {30});
      expect((await store.read('a', 55))!.isComplete, isFalse);
      expect(site.sent, lessThan(zip.length / 10));
    });

    test('the ones being heard come first, then the former ones', () async {
      site.files['a-67.zip'] = _zip(67);
      final order = <int>[];
      fetcher.arrivals.listen((arrival) => order.add(arrival.$3));
      await (await fetch(67, from: 20)).done;
      expect(order, [
        for (var i = 20; i <= 30; i++) i,
        for (var i = 0; i < 20; i++) i,
      ]);
    });

    test('contents read when the page opened are not read again', () async {
      site.files['a-112.zip'] = _zip(112);
      final preparing = fetcher.prepare(surah: 112, archives: ['a']);
      // The surah is asked for before they are there.
      final request = await fetch(112);
      await preparing;
      await request.done;
      final contents = site.requests.where((r) => r.contains('bytes=0-0'));
      expect(contents, hasLength(1));

      network.kind = NetworkKind.mobile;
      site.requests.clear();
      await fetcher.prepare(surah: 113, archives: ['a']);
      expect(site.requests, isEmpty);
    });

    test('a name with a path writes nowhere else', () async {
      site.files['a-112.zip'] = _zip(
        112,
        first: 1,
        nameOf: (ayah) => '../../../escaped/${_name(112, ayah)}',
      );
      await (await fetch(112)).done;
      expect(onPhone('a', 112), {1, 2, 3, 4});
      expect(
        root.listSync(recursive: true).map((entry) => p.basename(entry.path)),
        isNot(contains('escaped')),
      );
    });

    test('an address that expired is asked for again', () async {
      site
        ..files['a-55.zip'] = _zip(55, isShuffled: true)
        ..isRedirected = true
        ..linkLife = 9;
      await (await fetch(55)).done;
      expect(onPhone('a', 55), hasLength(79));
      expect(site._link, greaterThan(3));
    });
  });

  group('a voice with one file per verse', () {
    void publish(int surah, {int seed = 0, Set<int> without = const {}}) {
      final list = <String, Object>{};
      for (var ayah = 0; ayah <= quran.getVerseCount(surah); ayah++) {
        final bytes = _verse(ayah, seed: seed);
        site.files['b-${_name(surah, ayah)}'] = bytes;
        if (without.contains(ayah)) continue;
        list['$ayah'] = {
          'bytes': bytes.length,
          'crc': getCrc32(bytes),
          'ms': 520,
        };
      }
      site.files['b-$surah.json'] = utf8.encode(jsonEncode({'verses': list}));
    }

    final failed = throwsA(
      isA<FetchException>().having((e) => e.block, 'b', FetchBlock.failed),
    );
    setUp(() => separate = {'b'});

    test('is kept as the others are, with its list', () async {
      publish(112);
      await (await fetch(112, archives: ['b'])).done;
      for (var ayah = 0; ayah <= 4; ayah++) {
        expectVerse(112, ayah, id: 'b');
      }
      expect(site.requests, hasLength(6));
      final manifest = (await store.read('b', 112))!;
      expect(manifest.isComplete, isTrue);
      expect(manifest.source, endsWith('b-112.json'));

      // Everything is there: nothing is asked for again.
      await (await fetch(112, archives: ['b'])).done;
      expect(site.requests, hasLength(6));
    });

    test('one verse alone, with the Wolof of a zip', () async {
      publish(55);
      site.files['a-55.zip'] = _zip(55);
      final request = await fetch(
        55,
        archives: ['b', 'a'],
        ayahs: {30},
        from: 30,
      );
      await request.done;
      expect(onPhone('b', 55), {30});
      expect(onPhone('a', 55), {30});
      expect(
        [
          for (final asked in site.requests)
            if (asked.startsWith('b')) asked,
        ],
        ['b-55.json whole', 'b-055-030.mp3 whole'],
      );
    });

    test('a file that its platform changed is refused', () async {
      publish(112);
      site.files['b-${_name(112, 2)}'] = _verse(2, seed: 700);
      await expectLater((await fetch(112, archives: ['b'])).done, failed);
      expect(onPhone('b', 112), isNot(contains(2)));
      expect((await store.read('b', 112))!.isComplete, isFalse);

      // As it was again: the missing verse comes.
      publish(112);
      await (await fetch(112, archives: ['b'])).done;
      expect((await store.read('b', 112))!.isComplete, isTrue);
    });

    test('so is one longer than announced', () async {
      publish(112);
      site.files['b-${_name(112, 2)}'] = Uint8List(4000000);
      final request = await fetch(112, archives: ['b'], ayahs: {2}, from: 2);
      await expectLater(request.done, failed);
      expect(onPhone('b', 112), isEmpty);
    });

    test('a list that lacks a verse says nothing is ready', () async {
      publish(112, without: {3});
      await expectLater(fetch(112, archives: ['b']), failed);
      // Without an introduction, it is whole.
      publish(112, without: {0});
      await (await fetch(112, archives: ['b'])).done;
      expect(onPhone('b', 112), {1, 2, 3, 4});
    });

    test('its weight is asked for on mobile data', () async {
      publish(112);
      network.kind = NetworkKind.mobile;
      final request = await fetch(112, archives: ['b']);
      expect(request.block, FetchBlock.mobileData);
      expect(request.missingBytes, _verse(0).length * 5);
      fetcher.answer(request, accepts: true);
      await request.done;
    });
  });

  group('what is received is checked', () {
    test('a damaged verse is never kept', () async {
      final zip = site.files['a-112.zip'] = _zip(112);
      site.damage = (bytes, start) {
        if (bytes.length == zip.length) return bytes; // its contents
        final at = bytes.length ~/ 2;
        bytes[at] ^= 0xFF;
        return bytes;
      };
      final request = await fetch(112);
      await expectLater(
        request.done,
        throwsA(
          isA<FetchException>().having(
            (e) => e.block,
            'block',
            FetchBlock.failed,
          ),
        ),
      );
      final manifest = (await store.read('a', 112))!;
      expect(manifest.isComplete, isFalse);
      for (final ayah in manifest.verses.keys) {
        expectVerse(112, ayah);
      }

      site.damage = null;
      fetcher.retry(request);
      await until(() async => (await store.read('a', 112))!.isComplete);
      expect(request.block, isNull);
    });

    test('a connection that stops keeps the whole verses only', () async {
      site.files['a-67.zip'] = _zip(67);
      // The end of the archive passes, then about one verse at a time.
      final request = await fetcher.open(surah: 67, archives: const ['a']);
      site.cutAfter = 10000;
      fetcher.start(request);
      await request.done;
      for (var ayah = 0; ayah <= 30; ayah++) {
        expectVerse(67, ayah);
      }
      expect(
        Directory(
          folderOf('a', 67),
        ).listSync().where((file) => file.path.endsWith('.part')),
        isEmpty,
      );
    });

    test('an archive replaced meanwhile is never mixed', () async {
      site.files['a-67.zip'] = _zip(67);
      final first = await fetch(67, ayahs: {1, 2, 3}, from: 1);
      await first.done;
      // Verse 2 was corrected, and another one has another length.
      site.files['a-67.zip'] = _zip(67, changed: {2, 9}, first: 1);
      await (await fetch(67)).done;
      expectVerse(67, 1);
      expectVerse(67, 2, seed: 5000);
      expectVerse(67, 9, seed: 5000);
      expect((await store.read('a', 67))!.expected, isNot(contains(0)));
    });
  });

  group('a site that only gives whole archives', () {
    setUp(() {
      site
        ..givesParts = false
        ..files['a-55.zip'] = _zip(55, frames: 200);
    });

    test('is asked once, and every verse is kept', () async {
      final request = await fetch(55, ayahs: {3}, from: 3);
      expect(request.missingBytes, site.files['a-55.zip']!.length);
      await request.done;
      expect(onPhone('a', 55), hasLength(79));
      expect((await store.read('a', 55))!.isComplete, isTrue);
      expect(site.requests.where((line) => line.endsWith('whole')), [
        'a-55.zip whole',
      ]);
      expect(File(p.join(root.path, 'whole_a_055.zip')).existsSync(), isFalse);
    });

    test('is stopped at once when it was not agreed to', () async {
      network.kind = NetworkKind.mobile;
      final request = await fetch(55, ayahs: {3}, from: 3);
      expect(fetcher.needsAnswer(request.missingBytes), isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(request.block, FetchBlock.mobileData);
      expect(site.requests, isNot(contains('a-55.zip whole')));
      expect(Directory(folderOf('a', 55)).existsSync(), isFalse);

      fetcher.answer(request, accepts: true);
      await request.done;
      expect(onPhone('a', 55), hasLength(79));
    });
  });

  group('an app that stopped', () {
    test('while writing goes on from the verses that are whole', () async {
      site.files['a-112.zip'] = _zip(112);
      await (await fetch(112, ayahs: {1, 2}, from: 1)).done;
      final folder = folderOf('a', 112);
      // Killed between a file and its line, then in the middle of another.
      File(p.join(folder, _name(112, 3))).writeAsBytesSync(_verse(99));
      File(p.join(folder, '${_name(112, 4)}.part')).writeAsBytesSync([1, 2]);
      // And the phone lost one.
      File(p.join(folder, _name(112, 1))).deleteSync();

      await fetcher.dispose();
      launch();
      expect((await store.read('a', 112))!.verses.keys, {2});
      expect(onPhone('a', 112), {2});
      await (await fetch(112)).done;
      for (var ayah = 0; ayah <= 4; ayah++) {
        expectVerse(112, ayah);
      }
    });

    test('with a damaged manifest keeps the right verses', () async {
      site.files['a-112.zip'] = _zip(112);
      await (await fetch(112)).done;
      final folder = folderOf('a', 112);
      File(p.join(folder, 'manifest.json')).writeAsStringSync('{"schema":');
      File(p.join(folder, _name(112, 3))).writeAsBytesSync(_verse(99));
      await fetcher.dispose();
      launch();
      expect((await store.read('a', 112))!.isComplete, isFalse);
      site.requests.clear();
      await (await fetch(112)).done;
      expectVerse(112, 3);
      expect((await store.read('a', 112))!.isComplete, isTrue);
    });
  });

  test('an older download that lacks a verse is completed', () async {
    site.files['a-112.zip'] = _zip(112);
    downloaded = {'a'};
    final folder = Directory(folderOf('a', 112))..createSync(recursive: true);
    for (final ayah in const [0, 1, 2, 4]) {
      File(
        p.join(folder.path, _name(112, ayah)),
      ).writeAsBytesSync(_verse(ayah));
    }
    final kept = File(p.join(folder.path, _name(112, 1))).lastModifiedSync();
    final request = await fetch(112);
    await request.done;
    expectVerse(112, 3);
    final manifest = (await store.read('a', 112))!;
    expect(manifest.isComplete, isTrue);
    expect(manifest.keepFor, {'a'});
    expect(File(p.join(folder.path, _name(112, 1))).lastModifiedSync(), kept);
  });

  test('an older whole download asks for nothing', () async {
    final folder = Directory(folderOf('a', 112))..createSync(recursive: true);
    for (var ayah = 1; ayah <= 4; ayah++) {
      File(
        p.join(folder.path, _name(112, ayah)),
      ).writeAsBytesSync(_verse(ayah));
    }
    await (await fetch(112)).done;
    expect(site.requests, isEmpty);
    expect(File(p.join(folder.path, 'manifest.json')).existsSync(), isFalse);
  });

  group('the connection', () {
    test('lost, the download goes on by itself once it is back', () async {
      site.files['a-67.zip'] = _zip(67, isShuffled: true);
      final request = await fetcher.open(surah: 67, archives: const ['a']);
      final blocks = <FetchBlock?>[];
      request.blocks.listen(blocks.add);
      site.held = Completer();
      fetcher.start(request);
      await until(() => site.requests.length > 1);
      network.become(NetworkKind.offline);
      site
        ..isDown = true
        ..held!.complete();
      await until(() => request.block == FetchBlock.offline);
      await Future<void>.delayed(const Duration(milliseconds: 100));

      site.isDown = false;
      network.become(NetworkKind.wifi);
      await request.done;
      expect(blocks, containsAllInOrder([FetchBlock.offline, null]));
    });

    test('absent, what is there is known and the rest waits', () async {
      site.files['a-112.zip'] = _zip(112);
      await (await fetch(112, ayahs: {1, 2}, from: 1)).done;
      network.kind = NetworkKind.offline;
      final request = await fetch(112);
      expect(request.thereOf('a'), {1, 2});
      expect(request.versesOf('a'), {0, 1, 2, 3, 4});
      expect(request.block, FetchBlock.offline);
      network.become(NetworkKind.wifi);
      await request.done;
    });

    test('absent with nothing there, says so', () async {
      network.kind = NetworkKind.offline;
      await expectLater(
        fetcher.open(surah: 112, archives: const ['a']),
        throwsA(
          isA<FetchException>().having(
            (e) => e.block,
            'block',
            FetchBlock.offline,
          ),
        ),
      );
    });
  });

  group('mobile data', () {
    // 79 verses of 416 kB: 33 MB.
    late Uint8List heavy;
    setUpAll(() => heavy = _zip(55, frames: 2000));

    test('is never used without an answer', () async {
      site.files['a-112.zip'] = _zip(112);
      network.kind = NetworkKind.mobile;
      final request = await fetcher.open(surah: 112, archives: const ['a']);
      expect(fetcher.needsAnswer(request.missingBytes), isTrue);
      expect(request.missingBytes, 5 * 20 * fakeMp3FrameSize);
      fetcher.start(request);
      await Future<void>.delayed(const Duration(milliseconds: 80));
      expect(request.block, FetchBlock.mobileData);
      expect(onPhone('a', 112), isEmpty);

      network.become(NetworkKind.wifi);
      await request.done;
    });

    test('agreed to once, is not asked for again under 20 MB', () async {
      site.files['a-112.zip'] = _zip(112);
      network.kind = NetworkKind.mobile;
      isMobileAllowed = true;
      final request = await fetcher.open(surah: 112, archives: const ['a']);
      expect(fetcher.needsAnswer(request.missingBytes), isFalse);
      fetcher.start(request);
      await request.done;
    });

    test('above 20 MB is asked for, all the same', () async {
      site.files['a-55.zip'] = heavy;
      network.kind = NetworkKind.mobile;
      isMobileAllowed = true;
      final request = await fetcher.open(surah: 55, archives: const ['a']);
      expect(fetcher.needsAnswer(request.missingBytes), isTrue);
    });

    test('after Wi-Fi, only five verses ahead still come', () async {
      site.files['a-55.zip'] = heavy;
      isMobileAllowed = true;
      final request = await fetcher.open(surah: 55, archives: const ['a']);
      fetcher.arrivals.listen((arrival) {
        if (arrival.$3 == 3) network.become(NetworkKind.mobile);
      });
      fetcher.start(request);
      await until(() => request.block == FetchBlock.mobileData);
      expect(onPhone('a', 55), {0, 1, 2, 3, 4, 5});

      fetcher.heard(request, 2);
      await until(() => onPhone('a', 55).contains(7));
      await until(() => request.block == FetchBlock.mobileData);
      expect(onPhone('a', 55), {for (var i = 0; i <= 7; i++) i});

      fetcher.answer(request, accepts: true);
      await request.done;
      expect(onPhone('a', 55), hasLength(79));
    });
  });

  group('two requests', () {
    test('for the same verses download them once', () async {
      site.files['a-55.zip'] = _zip(55, isShuffled: true);
      final one = await fetcher.open(surah: 55, archives: const ['a']);
      final other = await fetcher.open(
        surah: 55,
        archives: const ['a'],
        ayahs: {40, 41},
        from: 40,
      );
      site.requests.clear();
      final arrived = <int>[];
      fetcher.arrivals.listen((arrival) => arrived.add(arrival.$3));
      fetcher
        ..start(one)
        ..start(other);
      await Future.wait([one.done, other.done]);
      expect(arrived.toSet(), hasLength(79));
      expect(arrived, hasLength(79));
      // What the player waits for did not wait for the rest.
      expect(arrived.indexOf(40), lessThan(8));
    });

    test('the last surah asked for goes before the former one', () async {
      site.files['a-55.zip'] = _zip(55, isShuffled: true);
      site.files['a-112.zip'] = _zip(112);
      final arrived = <int>[];
      fetcher.arrivals.listen((arrival) => arrived.add(arrival.$2));
      final long = await fetch(55);
      await until(() => arrived.length > 3);
      final short = await fetch(112);
      await short.done;
      expect(arrived.where((surah) => surah == 55).length, lessThan(40));
      await long.done;
      expect(onPhone('a', 55), hasLength(79));
    });

    test('a jump of the player is served at once', () async {
      site.files['a-55.zip'] = _zip(55, isShuffled: true);
      final arrived = <int>[];
      fetcher.arrivals.listen((arrival) => arrived.add(arrival.$3));
      final request = await fetch(55);
      await until(() => arrived.length > 3);
      final before = arrived.length;
      fetcher.need(request, 60);
      await request.done;
      expect(arrived.indexOf(60) - before, lessThan(4));
      expect(arrived.toSet(), hasLength(79));
    });

    test('« Télécharger » meanwhile keeps every verse', () async {
      site.files['a-55.zip'] = _zip(55, isShuffled: true);
      final request = await fetch(55);
      await until(() => onPhone('a', 55).length > 3);
      await Future.wait([
        request.done,
        fetcher.fetchAll('a', 55),
        for (var i = 0; i < 5; i++)
          store.updateKeepFor('a', 55, (former) => {...former, 'r$i'}),
      ]);
      await fetcher.dispose();
      launch();
      final manifest = (await store.read('a', 55))!;
      expect(manifest.verses, hasLength(79));
      expect(manifest.keepFor, {for (var i = 0; i < 5; i++) 'r$i'});
    });
  });

  test('a corrected surah is fetched again, but not a chosen one', () async {
    site
      ..files['a-112.zip'] = _zip(112)
      ..files['b-112.zip'] = _zip(112);
    versions = {'a': 1, 'b': 1};
    await (await fetch(112, archives: ['a', 'b'])).done;
    await store.updateKeepFor('b', 112, (_) => {'b'});

    site
      ..files['a-112.zip'] = _zip(112, changed: {2})
      ..files['b-112.zip'] = _zip(112, changed: {2});
    versions = {'a': 2, 'b': 2};
    // The index of the first version is still in memory.
    await fetcher.dispose();
    launch();
    await (await fetch(112, archives: ['a', 'b'])).done;
    expectVerse(112, 2, seed: 5000);
    expectVerse(112, 2, id: 'b');
    expect((await store.read('a', 112))!.version, 2);
  });

  test('a surah deleted meanwhile does not come back', () async {
    site.files['a-55.zip'] = _zip(55, isShuffled: true);
    final request = await fetch(55);
    request.done.ignore();
    await until(() => onPhone('a', 55).length > 3);
    fetcher.forget('a', 55);
    await store.replacing('a', 55, (folder) async {
      Directory(folder).deleteSync(recursive: true);
    });
    await Future<void>.delayed(const Duration(milliseconds: 150));
    expect(Directory(folderOf('a', 55)).existsSync(), isFalse);
  });

  test('a manifest says what it holds in a few words', () async {
    site.files['a-112.zip'] = _zip(112, first: 1);
    await (await fetch(112)).done;
    final json = jsonDecode(
      File(p.join(folderOf('a', 112), 'manifest.json')).readAsStringSync(),
    );
    expect(json, containsPair('expected', [1, 2, 3, 4]));
    expect(json, isNot(contains('isComplete')));
  });
}
