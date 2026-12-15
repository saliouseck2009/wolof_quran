import 'dart:developer';

import '../../../domain/entities/quiz/installed_quiz_content.dart';
import '../../../domain/repositories/quiz/quiz_content_repository.dart';
import '../../datasources/quiz/quiz_content_installer.dart';
import '../../datasources/quiz/quiz_content_store.dart';

class QuizContentRepositoryImpl implements QuizContentRepository {
  final QuizContentInstaller _installer;
  final QuizContentStore _store;

  QuizContentRepositoryImpl({
    required QuizContentInstaller installer,
    required QuizContentStore store,
  }) : _installer = installer,
       _store = store;

  @override
  Future<QuizContentUpdate> update() async {
    try {
      final (content, isNew) = await _installer.install();
      return QuizContentUpdate(content: content, installedNewVersion: isNew);
    } catch (e) {
      log(
        'QuizContentRepository: update failed, keeping installed content — $e',
      );
      return QuizContentUpdate(
        content: await _store.readCurrent(),
        installedNewVersion: false,
        error: '$e',
      );
    }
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
