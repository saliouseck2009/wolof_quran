import 'package:equatable/equatable.dart';

/// The quiz content version installed on the device, readable offline.
class InstalledQuizContent extends Equatable {
  final String contentVersion;

  /// Question ids never to be offered again, from the installed manifest.
  final Set<String> withdrawals;

  /// Ids of the packs installed for this version.
  final List<String> packIds;

  /// When the version was installed, in UTC.
  final DateTime installedAt;

  const InstalledQuizContent({
    required this.contentVersion,
    required this.withdrawals,
    required this.packIds,
    required this.installedAt,
  });

  @override
  List<Object?> get props => [
    contentVersion,
    withdrawals,
    packIds,
    installedAt,
  ];
}

/// Outcome of an update attempt. The installed content stays usable when
/// the download fails: [content] is then the previous version, or null on a
/// first launch without network.
class QuizContentUpdate extends Equatable {
  final InstalledQuizContent? content;

  /// True when this attempt installed a new version.
  final bool installedNewVersion;

  /// Why the update failed, for debug display; null on success.
  final String? error;

  const QuizContentUpdate({
    required this.content,
    required this.installedNewVersion,
    this.error,
  });

  @override
  List<Object?> get props => [content, installedNewVersion, error];
}

/// Counts shown by the prototype page.
class QuizContentSummary extends Equatable {
  final String contentVersion;
  final int recitCount;
  final int mancheCount;
  final int questionCount;

  /// Questions left once the withdrawals are removed.
  final int usableQuestionCount;

  const QuizContentSummary({
    required this.contentVersion,
    required this.recitCount,
    required this.mancheCount,
    required this.questionCount,
    required this.usableQuestionCount,
  });

  @override
  List<Object?> get props => [
    contentVersion,
    recitCount,
    mancheCount,
    questionCount,
    usableQuestionCount,
  ];
}
