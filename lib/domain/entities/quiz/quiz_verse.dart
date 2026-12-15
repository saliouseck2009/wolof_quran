import 'package:equatable/equatable.dart';

/// Verses that support a question: `surah:ayah` to `surah:ayahEnd`.
class QuizVerseRange extends Equatable {
  final int surah;
  final int ayah;
  final int ayahEnd;

  const QuizVerseRange({
    required this.surah,
    required this.ayah,
    required this.ayahEnd,
  });

  bool get isSingle => ayah == ayahEnd;

  @override
  List<Object?> get props => [surah, ayah, ayahEnd];
}

/// The verse of the « Voir le verset » help: it points to the passage
/// without giving the answer away.
class QuizVerseHint extends Equatable {
  final int surah;
  final int ayah;

  /// Why this verse helps without giving the answer (content note).
  final String reason;

  const QuizVerseHint({
    required this.surah,
    required this.ayah,
    required this.reason,
  });

  @override
  List<Object?> get props => [surah, ayah, reason];
}
