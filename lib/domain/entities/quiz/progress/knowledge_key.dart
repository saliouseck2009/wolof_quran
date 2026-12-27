import 'package:equatable/equatable.dart';

import '../mastery.dart' show MasteryWay;
import '../memorisation.dart';

/// What a review card is about: one piece of knowledge, whatever the
/// wording that presents it. Variants of a question are only
/// presentations of the same knowledge and share its card.
///
/// Stored as text (`recit:musa-MS13`), so new games add keys without a
/// schema change.
class KnowledgeKey extends Equatable {
  final String value;

  const KnowledgeKey._(this.value);

  /// A fact of a prophet story: `recit:<fait_id>`.
  factory KnowledgeKey.recit(String factId) => KnowledgeKey._('recit:$factId');

  /// A verse of a surah test, in format A or B:
  /// `epreuve:<surah>:<ayah>:<A|B>`.
  factory KnowledgeKey.epreuve(int surah, int ayah, String format) {
    if (format != 'A' && format != 'B') {
      throw ArgumentError.value(format, 'format', 'must be A or B');
    }
    return KnowledgeKey._('epreuve:$surah:$ayah:$format');
  }

  /// A surah to guess, by ear or by reading:
  /// `devine:<surah>:<ecoute|lecture>`.
  factory KnowledgeKey.devine(int surah, {required bool listening}) =>
      KnowledgeKey._('devine:$surah:${listening ? 'ecoute' : 'lecture'}');

  /// What is known of a surah: `sourate:num-067:numero`,
  /// `sourate:num-067:nom` or `sourate:sens-067` (see `SurahFactKind`).
  factory KnowledgeKey.sourate(String factId) =>
      KnowledgeKey._('sourate:$factId');

  /// A verse of the memorisation game: which surah it is from, or which
  /// verse follows it: `memo:<surah>:<ayah>:<sourate|suite>`.
  factory KnowledgeKey.memo(int surah, int ayah, MemoFormat format) =>
      KnowledgeKey._('memo:$surah:$ayah:${format.id}');

  /// A verse of the mastery path: `verset:<surah>:<ayah>`, or
  /// `oreille:<surah>:<ayah>` by ear.
  factory KnowledgeKey.verse(
    int surah,
    int ayah, [
    MasteryWay way = MasteryWay.reading,
  ]) => KnowledgeKey._('${way.kind}:$surah:$ayah');

  /// The number of a surah, to know by heart: `numero:<surah>`.
  factory KnowledgeKey.surahNumber(int surah) =>
      KnowledgeKey._('numero:$surah');

  /// Reads a stored key. Throws [FormatException] for an unknown kind.
  factory KnowledgeKey.parse(String value) {
    final separator = value.indexOf(':');
    final kind = separator > 0 ? value.substring(0, separator) : '';
    if (!_games.containsKey(kind) || separator == value.length - 1) {
      throw FormatException('Unknown knowledge key', value);
    }
    return KnowledgeKey._(value);
  }

  static const Map<String, String> _games = {
    'recit': 'recits',
    'epreuve': 'epreuve',
    'devine': 'devine',
    'sourate': 'sourates',
    'memo': 'memorisation',
    'verset': 'maitrise',
    'oreille': 'maitrise',
    'numero': 'sourates',
  };

  /// The game the knowledge comes from (`recits` for `recit:…`).
  String get game => _games[value.substring(0, value.indexOf(':'))]!;

  @override
  List<Object?> get props => [value];

  @override
  String toString() => value;
}
