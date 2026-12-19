import 'package:equatable/equatable.dart';

enum ReminderKind { reminder, invocation }

/// A reminder (a verse passage with a title and a theme) or an invocation
/// of the Quran, in the language it was loaded for.
class ReminderCard extends Equatable {
  final String id;
  final ReminderKind kind;
  final int surah;
  final int startAyah;
  final int endAyah;

  /// Theme id (`esperance_et_reconfort`); its label comes from the app
  /// texts.
  final String theme;

  /// Reminder type (`rappel`, `conseil`, `mise_en_garde`…); empty for an
  /// invocation.
  final String type;
  final String title;

  /// The Quranic text shown on the card: the passage, or for an invocation
  /// the invocation itself.
  final String arabic;

  /// Its translation; empty in Arabic.
  final String translation;
  final String? context;

  /// Who said the invocation.
  final String? who;

  /// For an invocation that is only part of its verse: the whole verse.
  final String? fullArabic;
  final String? fullTranslation;

  /// Other places of the same invocation (`23:39`).
  final List<String> otherReferences;

  const ReminderCard({
    required this.id,
    required this.kind,
    required this.surah,
    required this.startAyah,
    required this.endAyah,
    required this.theme,
    required this.title,
    required this.arabic,
    required this.translation,
    this.type = '',
    this.context,
    this.who,
    this.fullArabic,
    this.fullTranslation,
    this.otherReferences = const [],
  });

  /// The invocation is only part of its verse.
  bool get isPartial => fullArabic != null && fullArabic != arabic;

  @override
  List<Object?> get props => [
    id,
    kind,
    surah,
    startAyah,
    endAyah,
    theme,
    type,
    title,
    arabic,
    translation,
    context,
    who,
    fullArabic,
    fullTranslation,
    otherReferences,
  ];
}
