import 'package:equatable/equatable.dart';

enum ReminderKind { reminder, invocation }

class ReminderCard extends Equatable {
  final String id;
  final ReminderKind kind;
  final int surah;
  final int startAyah;
  final int endAyah;
  final String theme;
  final String title;
  final String arabic;
  final String translation;
  final String? context;
  final String? who;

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
    this.context,
    this.who,
  });

  @override
  List<Object?> get props => [
    id,
    kind,
    surah,
    startAyah,
    endAyah,
    theme,
    title,
    arabic,
    translation,
    context,
    who,
  ];
}
