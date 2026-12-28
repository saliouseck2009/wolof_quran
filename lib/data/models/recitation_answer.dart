import 'package:quran/quran.dart' as quran;

import 'audio_catalog_json.dart';

/// What our server says of one voice of Quran Foundation, and when: see
/// `docs/quiz/PROPOSITION-SERVEUR-CLOUDFLARE.md`, part 2.
class RecitationState {
  const RecitationState({
    required this.answeredAt,
    required this.keepFor,
    this.isRemoved = false,
    this.verseUrl,
    this.missing = const {},
    this.otherUrls = const {},
  });

  final DateTime answeredAt;

  /// How long the phone may keep its files after [answeredAt].
  final Duration keepFor;

  /// Taken away: nothing of it may stay.
  final bool isRemoved;

  /// Null once removed.
  final String? verseUrl;

  /// The verses that no longer exist, as `2:3`.
  final Set<String> missing;

  /// Those whose address does not follow [verseUrl].
  final Map<String, String> otherUrls;

  /// Whether its time is over at [now]. A clock put back before the answer
  /// tells nothing: the time is over too.
  bool isOverAt(DateTime now) =>
      now.isBefore(answeredAt) || now.isAfter(answeredAt.add(keepFor));

  Map<String, Object?> toJson() => {
    'answered_at': answeredAt.millisecondsSinceEpoch,
    'keep_for_s': keepFor.inSeconds,
    if (isRemoved) 'removed': true,
    'url': ?verseUrl,
    if (missing.isNotEmpty) 'missing': missing.toList(),
    if (otherUrls.isNotEmpty) 'other_urls': otherUrls,
  };

  /// What [toJson] wrote. Null for anything else.
  static RecitationState? fromJson(Object? json) {
    if (json case {
      'answered_at': final int answeredAt,
      'keep_for_s': final int keepFor,
    }) {
      final url = json['url'];
      return RecitationState(
        answeredAt: DateTime.fromMillisecondsSinceEpoch(answeredAt),
        keepFor: Duration(seconds: keepFor),
        isRemoved: json['removed'] == true,
        verseUrl: url is String ? url : null,
        missing: {...?_strings(json['missing'])},
        otherUrls: _addresses(json['other_urls']) ?? const {},
      );
    }
    return null;
  }
}

/// The addresses of the verses of a surah, 0 for the basmala that opens it:
/// the first verse of the Quran, but before the first surah, whose verse it
/// is, and the ninth.
Map<int, String> foundationVerses(
  int surah, {
  required String verseUrl,
  RecitationState? state,
}) {
  String? address(int ofSurah, int ayah) =>
      foundationVerse(ofSurah, ayah, verseUrl: verseUrl, state: state);

  return {
    if (surah != 1 && surah != 9) 0: ?address(1, 1),
    for (var ayah = 1; ayah <= quran.getVerseCount(surah); ayah++)
      ayah: ?address(surah, ayah),
  };
}

/// The address of one verse, null when it was taken away.
String? foundationVerse(
  int surah,
  int ayah, {
  required String verseUrl,
  RecitationState? state,
}) {
  final key = '$surah:$ayah';
  if (state?.missing.contains(key) ?? false) return null;
  return state?.otherUrls[key] ??
      verseAddress(state?.verseUrl ?? verseUrl, surah, ayah);
}

/// Reads an answer of the server. The voices that cannot be trusted are left
/// out, and their time goes on; a field unknown to this version is ignored.
///
/// Throws a [FormatException] for what is not an answer at all.
Map<String, RecitationState> recitationsFromAnswer(
  Object? json, {
  required DateTime now,
}) {
  if (json is! Map || json['version'] != 1 || json['voices'] is! List) {
    throw const FormatException('Not an answer about the recitations');
  }
  return {
    for (final voice in json['voices'] as List)
      if (voice case {'id': final String id})
        if (_stateFrom(voice, now) case final state?) id: state,
  };
}

RecitationState? _stateFrom(Map<dynamic, dynamic> json, DateTime now) {
  switch (json['state']) {
    case 'removed':
      return RecitationState(
        answeredAt: now,
        keepFor: Duration.zero,
        isRemoved: true,
      );
    case 'ok':
      final url = json['url'];
      final keepFor = json['keep_for_s'];
      final missing = _strings(json['missing'] ?? const []);
      final others = _addresses(json['other_urls'] ?? const {});
      if (url is! String ||
          !url.contains('{sss}') ||
          !url.contains('{aaa}') ||
          keepFor is! int ||
          missing == null ||
          others == null) {
        return null;
      }
      final pattern = url
          .replaceAll('{sss}', '{surah}')
          .replaceAll('{aaa}', '{ayah}');
      if (!isFoundationAddress(verseAddress(pattern, 1, 1)) ||
          !others.values.every(isFoundationAddress)) {
        return null;
      }
      return RecitationState(
        answeredAt: now,
        // Their terms never allow more, whatever the answer says.
        keepFor: Duration(seconds: keepFor.clamp(0, _week.inSeconds)),
        verseUrl: pattern,
        missing: {...missing},
        otherUrls: others,
      );
    default:
      return null; // For a later version of the app.
  }
}

const _week = Duration(days: 7);

List<String>? _strings(Object? json) =>
    json is List && json.every((entry) => entry is String)
    ? json.cast<String>()
    : null;

Map<String, String>? _addresses(Object? json) =>
    json is Map &&
        json.entries.every(
          (entry) => entry.key is String && entry.value is String,
        )
    ? json.cast<String, String>()
    : null;
