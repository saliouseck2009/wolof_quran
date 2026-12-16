import 'dart:developer';

import '../../../core/reading/local_date.dart';
import '../../../domain/entities/quiz/installed_quiz_content.dart';
import '../../../domain/repositories/quiz/quiz_content_repository.dart';
import '../../datasources/quiz/quiz_content_exception.dart';
import '../../datasources/quiz/quiz_content_installer.dart';
import '../../datasources/quiz/quiz_content_store.dart';

class QuizContentRepositoryImpl implements QuizContentRepository {
  final QuizContentInstaller _installer;
  final QuizContentStore _store;
  final LocalDate Function() _today;
  Future<QuizContentUpdate>? _running;

  /// [today] gives the local day of the daily check.
  QuizContentRepositoryImpl({
    required QuizContentInstaller installer,
    required QuizContentStore store,
    LocalDate Function()? today,
  }) : _installer = installer,
       _store = store,
       _today = today ?? LocalDate.today;

  @override
  Future<QuizContentUpdate> update({
    bool force = false,
    void Function(int doneBytes, int totalBytes)? onProgress,
  }) {
    // Two callers at once (app launch and quiz opening) share one check;
    // only the first one gets the progress.
    return _running ??= _update(
      force,
      onProgress,
    ).whenComplete(() => _running = null);
  }

  Future<QuizContentUpdate> _update(
    bool force,
    void Function(int, int)? onProgress,
  ) async {
    final state = await _store.readUpdateState();
    final current = await _store.readCurrent();
    final today = _today();
    if (!force && current != null && state.checkedOn == today) {
      return QuizContentUpdate(
        content: current,
        installedNewVersion: false,
        appUpdateRequired: state.appUpdateRequired,
        skipped: true,
      );
    }
    try {
      final result = await _installer.installIfChanged(
        etag: state.etag,
        onProgress: onProgress,
      );
      await _store.writeUpdateState(
        QuizUpdateState(etag: result.etag, checkedOn: today),
      );
      return QuizContentUpdate(
        content: result.content,
        installedNewVersion: result.installedNewVersion,
      );
    } on QuizAppUpdateRequired catch (e) {
      log('QuizContentRepository: $e, keeping installed content');
      // The manifest was read: no need to ask again today. Its validator
      // is not kept, so the next check reads it whole.
      await _store.writeUpdateState(
        QuizUpdateState(checkedOn: today, appUpdateRequired: e.minVersion),
      );
      return QuizContentUpdate(
        content: current,
        installedNewVersion: false,
        error: '$e',
        appUpdateRequired: e.minVersion,
      );
    } catch (e) {
      log(
        'QuizContentRepository: update failed, keeping installed content — $e',
      );
      // Not marked as checked: the next opening tries again.
      return QuizContentUpdate(
        content: await _store.readCurrent(),
        installedNewVersion: false,
        error: '$e',
      );
    }
  }

  @override
  Future<QuizContentUpdate?> refreshIfInstalled() async {
    if (await _store.readCurrent() == null) return null;
    return update();
  }

  @override
  Future<InstalledQuizContent?> installed() => _store.readCurrent();

  @override
  Future<QuizContentSummary?> summary() async {
    final content = await _store.readCurrent();
    if (content == null || !content.packIds.contains('recits')) return null;
    final recits = await _store.readPack(content.contentVersion, 'recits');
    final questions = (recits['questions'] as List? ?? const [])
        .whereType<Map>()
        .toList();
    return QuizContentSummary(
      contentVersion: content.contentVersion,
      recitCount: (recits['recits'] as List? ?? const []).length,
      mancheCount: (recits['manches'] as List? ?? const []).length,
      questionCount: questions.length,
      usableQuestionCount: questions
          .where((q) => !content.withdrawals.contains(q['id']))
          .length,
    );
  }
}
