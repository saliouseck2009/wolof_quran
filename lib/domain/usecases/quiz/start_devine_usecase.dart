import 'dart:math';

import 'package:quran/quran.dart' as quran;
import 'package:uuid/uuid.dart';

import '../../../core/quiz/quiz_clock.dart';
import '../../entities/quiz/devine_catalog.dart';
import '../../entities/quiz/progress/answer_outcome.dart';
import '../../entities/quiz/progress/knowledge_key.dart';
import '../../entities/quiz/progress/progress_rules.dart';
import '../../entities/quiz/quiz_text_keys.dart';
import '../../entities/quiz/quiz_verse.dart';
import '../../entities/quiz/recits_catalog.dart';
import '../../entities/quiz/session/quiz_session.dart';
import '../../repositories/quiz/devine_repository.dart';
import '../../repositories/quiz/quiz_progress_repository.dart';
import '../../repositories/quiz/quiz_rules_repository.dart';
import '../../repositories/quiz/quiz_texts_repository.dart';

class StartDevineUseCase {
  StartDevineUseCase({
    required this.devine,
    required this.rules,
    required this.texts,
    required this.progress,
    required this.clock,
    Random? random,
    this.uuid = const Uuid(),
  }) : random = random ?? Random();

  final DevineRepository devine;
  final QuizRulesRepository rules;
  final QuizTextsRepository texts;
  final QuizProgressRepository progress;
  final QuizClock clock;
  final Random random;
  final Uuid uuid;

  Future<QuizSession> call({
    required bool listening,
    required String level,
    required Set<String> playedExcerptIds,
  }) async {
    final mode = listening ? 'ecoute' : 'lecture';
    final existing = await progress.inProgress(QuizSessionKind.devine, mode);
    if (existing != null) return existing;
    final catalog = await devine.catalog();
    final ruleSet = await rules.rules();
    final copy = await texts.texts();
    final picks = drawDevineSeries(
      catalog: catalog,
      level: level,
      listening: listening,
      count: ruleSet.devineQuestionCount,
      playedExcerptIds: playedExcerptIds,
      random: random,
    );
    final question = copy.of(QuizTextKeys.questionDevineQuestion);
    final items = [
      for (final pick in picks)
        QuizItem(
          questionId: pick.excerpt.id,
          knowledgeKey: KnowledgeKey.devine(
            pick.excerpt.surah,
            listening: listening,
          ),
          game: 'devine',
          reformulated: false,
          question: question,
          choices: [
            for (final surah in pick.choices)
              QuizChoice(
                text: '$surah · ${quran.getSurahName(surah)}',
                correct: surah == pick.excerpt.surah,
              ),
          ],
          explanation: pick.excerpt.note,
          link: QuizVerseRange(
            surah: pick.excerpt.surah,
            ayah: pick.excerpt.startAyah,
            ayahEnd: pick.excerpt.endAyah,
          ),
          hint: null,
          context: {
            'mode': mode,
            'level': level,
            'surah': '${pick.excerpt.surah}',
            'fresh': '${!playedExcerptIds.contains(pick.excerpt.id)}',
          },
        ),
    ];
    final now = clock.nowUtc();
    return progress.createSession(
      QuizSession(
        id: uuid.v4(),
        kind: QuizSessionKind.devine,
        ref: mode,
        contentVersion: catalog.contentVersion,
        rules: ProgressRules.from(ruleSet),
        params: QuizGameParams.devine,
        items: items,
        queue: [for (var i = 0; i < items.length; i++) QueueEntry(i)],
        position: 0,
        streak: 0,
        pendingHelp: HelpUsage.none,
        status: QuizSessionStatus.inProgress,
        result: null,
        answers: const [],
        createdAt: now,
        updatedAt: now,
      ),
    );
  }
}
