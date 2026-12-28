import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/data/models/audio_catalog_json.dart';
import 'package:wolof_quran/data/models/recitation_answer.dart';

const _url =
    'https://mirrors.quranicaudio.com/everyayah/Husary_64kbps/{sss}{aaa}.mp3';
const _pattern =
    'https://mirrors.quranicaudio.com/everyayah/Husary_64kbps/{surah}{ayah}.mp3';

Map<String, Object?> _answer(List<Object?> voices) => {
  'version': 1,
  'generated_at': '2026-12-28T11:10:50.151Z',
  'source': 'ok',
  'attention': ['husary:changed'],
  'something_new': 3,
  'voices': voices,
};

Map<String, Object?> _husary([Map<String, Object?> more = const {}]) => {
  'id': 'husary',
  'qf_id': 6,
  'state': 'ok',
  'checked_at': '2026-12-28T11:17:00.000Z',
  'keep_for_s': 604800,
  'url': _url,
  'missing': <String>[],
  'other_urls': <String, String>{},
  ...more,
};

void main() {
  final now = DateTime(2026, 12, 28, 12);
  RecitationState? read(Map<String, Object?> voice) =>
      recitationsFromAnswer(_answer([voice]), now: now)['husary'];

  test('an answer gives the time left and the addresses', () {
    final state = read(
      _husary({
        'missing': ['2:3'],
        'other_urls': {'2:4': 'https://verses.quran.com/Husary/mp3/002004.mp3'},
      }),
    )!;
    expect(state.answeredAt, now);
    expect(state.isOverAt(now.add(const Duration(days: 7))), isFalse);
    expect(state.isOverAt(now.add(const Duration(days: 7, hours: 1))), isTrue);
    // The clock was put back.
    expect(state.isOverAt(now.subtract(const Duration(hours: 1))), isTrue);

    final verses = foundationVerses(2, verseUrl: _pattern, state: state);
    expect(verses, hasLength(286));
    expect(verses[0], endsWith('/001001.mp3'));
    expect(verses[1], endsWith('/002001.mp3'));
    expect(verses.containsKey(3), isFalse);
    expect(verses[4], 'https://verses.quran.com/Husary/mp3/002004.mp3');

    final again = RecitationState.fromJson(state.toJson())!;
    expect(again.toJson(), state.toJson());
    expect(foundationVerses(2, verseUrl: '', state: again), verses);
  });

  test('the basmala opens each surah, but the first and the ninth', () {
    for (final (surah, isOpened) in const [
      (1, false),
      (9, false),
      (112, true),
    ]) {
      expect(
        foundationVerses(surah, verseUrl: _pattern).containsKey(0),
        isOpened,
      );
    }
  });

  test('a file never stays more than a week, whatever is said', () {
    final state = read(_husary({'keep_for_s': 60 * 60 * 24 * 365}))!;
    expect(state.keepFor, const Duration(days: 7));
  });

  test('a voice taken away', () {
    final state = read({'id': 'husary', 'state': 'removed'})!;
    expect(state.isRemoved, isTrue);
    expect(RecitationState.fromJson(state.toJson())!.isRemoved, isTrue);
  });

  test('what cannot be trusted is left out, and hides nothing else', () {
    for (final wrong in [
      _husary({'state': 'paused'}),
      _husary({'url': 'https://example.org/{sss}{aaa}.mp3'}),
      _husary({'url': 'http://everyayah.com/{sss}{aaa}.mp3'}),
      _husary({'url': 'https://everyayah.com/001001.mp3'}),
      _husary({
        'other_urls': {'2:4': 'https://everyayah.com.example.org/a.mp3'},
      }),
      _husary({'keep_for_s': null}),
      _husary({'missing': 3}),
    ]) {
      final voices = recitationsFromAnswer(
        _answer([
          wrong,
          'x',
          {..._husary(), 'id': 'alafasy'},
        ]),
        now: now,
      );
      expect(voices.keys, ['alafasy'], reason: '$wrong');
    }
  });

  test('anything else is not an answer', () {
    for (final json in [
      null,
      [],
      {'version': 2, 'voices': <Object>[]},
      {'version': 1},
    ]) {
      expect(
        () => recitationsFromAnswer(json, now: now),
        throwsFormatException,
      );
    }
  });

  group('the catalogue', () {
    Map<String, Object?> voice([Map<String, Object?> more = const {}]) => {
      'id': 'husary',
      'name': 'Al-Husary',
      'arabicName': 'x',
      'content': 'arabic',
      'layout': 'foundation',
      'verseUrl': _pattern,
      'surahs': {
        '1': {'bytes': 400000, 'version': 1},
      },
      ...more,
    };

    test('takes a voice of Quran Foundation, and writes it again', () {
      final archives = archivesFromJson([voice()]);
      expect(archives.single.isFoundation, isTrue);
      expect(archives.single.verseUrl, _pattern);
      final again = archivesFromJson(archivesToJson(archives));
      expect(again.single.verseUrl, _pattern);
      expect(again.single.surahs, archives.single.surahs);
    });

    test('never takes a copy of it, nor another site', () {
      expect(
        archivesFromJson([
          voice({
            'layout': 'zip',
            'baseUrl': 'https://github.com/saliouseck2009/quran/x',
          }),
          voice({'id': 'ayyub'}),
          voice({'verseUrl': 'https://example.org/{surah}{ayah}.mp3'}),
        ]),
        isEmpty,
      );
    });
  });
}
