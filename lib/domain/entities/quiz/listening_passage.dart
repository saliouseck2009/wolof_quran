import 'package:equatable/equatable.dart';

enum ListeningPassageStatus {
  /// Questions ready, not opened yet (also after « Plus tard »).
  pending('pending'),

  /// « Répondre » was opened: the passage and its questions are fixed.
  started('started'),

  /// The summary was shown.
  completed('completed');

  final String storageName;

  const ListeningPassageStatus(this.storageName);

  static ListeningPassageStatus fromStorage(String name) =>
      values.firstWhere((status) => status.storageName == name);
}

/// Consecutive tafsir verses of one surah heard to their end, and the
/// questions « Après l'écoute » drew on them.
class ListeningPassage extends Equatable {
  /// `ecoute:<reciter>:<surah>:<start>:<created ms>`: the reciter is kept in
  /// the id, so the tafsir can be loaded again after a restart.
  final String id;
  final int surah;
  final int startAyah;
  final int endAyah;

  /// Where « Reprendre l'écoute au verset N » starts; null at the end of the
  /// surah.
  final int? nextAyah;
  final ListeningPassageStatus status;

  /// Ids of `epreuve` questions.
  final List<String> questionIds;
  final String contentVersion;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;

  const ListeningPassage({
    required this.id,
    required this.surah,
    required this.startAyah,
    required this.endAyah,
    required this.nextAyah,
    required this.status,
    required this.questionIds,
    required this.contentVersion,
    required this.createdAt,
    required this.updatedAt,
    this.completedAt,
  });

  static String idFor({
    required String reciterId,
    required int surah,
    required int startAyah,
    required DateTime createdAt,
  }) =>
      'ecoute:$reciterId:$surah:$startAyah:${createdAt.millisecondsSinceEpoch}';

  /// The tafsir reciter the passage was heard with.
  String? get reciterId {
    final parts = id.split(':');
    if (parts.length < 5 || parts.first != 'ecoute') return null;
    // A reciter id could hold ':' itself: everything between the prefix
    // and the three trailing numbers.
    return parts.sublist(1, parts.length - 3).join(':');
  }

  ListeningPassage copyWith({
    int? endAyah,
    int? nextAyah,
    bool clearNextAyah = false,
    ListeningPassageStatus? status,
    List<String>? questionIds,
    DateTime? updatedAt,
    DateTime? completedAt,
  }) => ListeningPassage(
    id: id,
    surah: surah,
    startAyah: startAyah,
    endAyah: endAyah ?? this.endAyah,
    nextAyah: clearNextAyah ? null : nextAyah ?? this.nextAyah,
    status: status ?? this.status,
    questionIds: questionIds ?? this.questionIds,
    contentVersion: contentVersion,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    completedAt: completedAt ?? this.completedAt,
  );

  @override
  List<Object?> get props => [
    id,
    surah,
    startAyah,
    endAyah,
    nextAyah,
    status,
    questionIds,
    contentVersion,
    createdAt,
    updatedAt,
    completedAt,
  ];
}
