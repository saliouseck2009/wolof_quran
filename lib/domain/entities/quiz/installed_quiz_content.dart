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

  /// SHA-256 of each installed pack's JSON, from the manifest, so a later
  /// version can reuse a pack that did not change. Empty for content
  /// installed before they were kept.
  final Map<String, String> packHashes;

  const InstalledQuizContent({
    required this.contentVersion,
    required this.withdrawals,
    required this.packIds,
    required this.installedAt,
    this.packHashes = const {},
  });

  @override
  List<Object?> get props => [
    contentVersion,
    withdrawals,
    packIds,
    installedAt,
    packHashes,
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

  /// The app version the hosted content needs, when it is newer than the
  /// installed app: the content was not updated, the app should be.
  final String? appUpdateRequired;

  /// True when the daily check had already run today: nothing was read.
  final bool skipped;

  const QuizContentUpdate({
    required this.content,
    required this.installedNewVersion,
    this.error,
    this.appUpdateRequired,
    this.skipped = false,
  });

  @override
  List<Object?> get props => [
    content,
    installedNewVersion,
    error,
    appUpdateRequired,
    skipped,
  ];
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
