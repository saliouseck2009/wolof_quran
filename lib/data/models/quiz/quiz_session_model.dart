import 'dart:convert';

import '../../../core/reading/local_date.dart';
import '../../../domain/entities/quiz/progress/answer_outcome.dart';
import '../../../domain/entities/quiz/progress/knowledge_key.dart';
import '../../../domain/entities/quiz/progress/progress_rules.dart';
import '../../../domain/entities/quiz/progress/review_card.dart';
import '../../../domain/entities/quiz/quiz_verse.dart';
import '../../../domain/entities/quiz/recits_catalog.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';

/// Rows of the quiz tables to entities and back.
class QuizSessionModel {
  const QuizSessionModel._();

  static Map<String, Object?> toRow(QuizSession session) => {
    'id': session.id,
    'kind': session.kind.storageName,
    'ref': session.ref,
    'content_version': session.contentVersion,
    'rules_json': jsonEncode(session.rules.toJson()),
    'params_json': jsonEncode(session.params.toJson()),
    'items_json': jsonEncode([
      for (final item in session.items) itemToJson(item),
    ]),
    'queue_json': queueToJson(session.queue),
    'position': session.position,
    'streak': session.streak,
    'pending_help_json': session.pendingHelp.any
        ? jsonEncode(session.pendingHelp.toJson())
        : null,
    'status': session.status.storageName,
    'result_json': session.result == null
        ? null
        : jsonEncode(session.result!.toJson()),
    'created_at': session.createdAt.millisecondsSinceEpoch,
    'updated_at': session.updatedAt.millisecondsSinceEpoch,
    'context_json': session.context.isEmpty
        ? null
        : jsonEncode(session.context),
  };

  static QuizSession fromRow(
    Map<String, Object?> row,
    List<RecordedAnswer> answers,
  ) {
    final help = row['pending_help_json'] as String?;
    final result = row['result_json'] as String?;
    final context = row['context_json'] as String?;
    return QuizSession(
      id: row['id']! as String,
      kind: QuizSessionKind.fromStorage(row['kind']! as String),
      ref: row['ref']! as String,
      contentVersion: row['content_version']! as String,
      rules: ProgressRules.fromJson(_map(row['rules_json'])),
      params: QuizGameParams.fromJson(_map(row['params_json'])),
      items: [
        for (final item in jsonDecode(row['items_json']! as String) as List)
          itemFromJson(item as Map<String, dynamic>),
      ],
      queue: queueFromJson(row['queue_json']! as String),
      position: row['position']! as int,
      streak: row['streak']! as int,
      pendingHelp: help == null
          ? HelpUsage.none
          : HelpUsage.fromJson(jsonDecode(help) as Map<String, dynamic>),
      status: QuizSessionStatus.fromStorage(row['status']! as String),
      result: result == null
          ? null
          : QuizSessionResult.fromJson(
              jsonDecode(result) as Map<String, dynamic>,
            ),
      answers: answers,
      createdAt: DateTime.fromMillisecondsSinceEpoch(
        row['created_at']! as int,
        isUtc: true,
      ),
      updatedAt: DateTime.fromMillisecondsSinceEpoch(
        row['updated_at']! as int,
        isUtc: true,
      ),
      context: context == null
          ? const {}
          : jsonDecode(context) as Map<String, dynamic>,
    );
  }

  static Map<String, dynamic> _map(Object? json) =>
      jsonDecode(json! as String) as Map<String, dynamic>;

  static String queueToJson(List<QueueEntry> queue) => jsonEncode([
    for (final entry in queue) [entry.itemIndex, entry.attempt],
  ]);

  static List<QueueEntry> queueFromJson(String json) => [
    for (final entry in jsonDecode(json) as List)
      QueueEntry((entry as List)[0] as int, entry[1] as int),
  ];

  static Map<String, Object?> itemToJson(QuizItem item) => {
    'question_id': item.questionId,
    'knowledge_key': item.knowledgeKey.value,
    'game': item.game,
    'reformulated': item.reformulated,
    'question': item.question,
    'choices': [
      for (final choice in item.choices)
        {'text': choice.text, 'correct': choice.correct},
    ],
    'explanation': item.explanation,
    'link': {
      'surah': item.link.surah,
      'ayah': item.link.ayah,
      'ayah_end': item.link.ayahEnd,
    },
    'hint': item.hint == null
        ? null
        : {
            'surah': item.hint!.surah,
            'ayah': item.hint!.ayah,
            'reason': item.hint!.reason,
          },
    'context': item.context,
  };

  static QuizItem itemFromJson(Map<String, dynamic> json) {
    final link = json['link'] as Map<String, dynamic>;
    final hint = json['hint'] as Map<String, dynamic>?;
    return QuizItem(
      questionId: json['question_id'] as String,
      knowledgeKey: KnowledgeKey.parse(json['knowledge_key'] as String),
      game: json['game'] as String,
      reformulated: json['reformulated'] as bool? ?? false,
      question: json['question'] as String,
      choices: [
        for (final choice in json['choices'] as List)
          QuizChoice(
            text: (choice as Map)['text'] as String,
            correct: choice['correct'] as bool,
          ),
      ],
      explanation: json['explanation'] as String,
      link: QuizVerseRange(
        surah: link['surah'] as int,
        ayah: link['ayah'] as int,
        ayahEnd: link['ayah_end'] as int,
      ),
      hint: hint == null
          ? null
          : QuizVerseHint(
              surah: hint['surah'] as int,
              ayah: hint['ayah'] as int,
              reason: hint['reason'] as String? ?? '',
            ),
      context: {
        for (final entry
            in (json['context'] as Map<String, dynamic>? ?? const {}).entries)
          entry.key: '${entry.value}',
      },
    );
  }

  static RecordedAnswer answerFromRow(Map<String, Object?> row) {
    final help = row['help_json'] as String?;
    return RecordedAnswer(
      itemIndex: row['item_index']! as int,
      attempt: row['attempt']! as int,
      questionId: row['question_id']! as String,
      outcome: AnswerOutcome.fromStorage(row['outcome']! as String),
      help: help == null
          ? HelpUsage.none
          : HelpUsage.fromJson(jsonDecode(help) as Map<String, dynamic>),
      chosenIndex: row['chosen_index']! as int,
      localDate: LocalDate.parse(row['local_date']! as String),
      durationMs: row['duration_ms'] as int?,
    );
  }

  static Map<String, Object?> cardToRow(ReviewCard card, int nowMs) => {
    'knowledge_key': card.key.value,
    'game': card.game,
    'step_index': card.stepIndex,
    'due_date': card.dueDate.toIso(),
    'mastered': card.mastered ? 1 : 0,
    'mastered_date': card.masteredDate?.toIso(),
    'last_question_id': card.lastQuestionId,
    'last_wrong_date': card.lastWrongDate?.toIso(),
    'lapses': card.lapses,
    'updated_at': nowMs,
  };

  static ReviewCard cardFromRow(Map<String, Object?> row) => ReviewCard(
    key: KnowledgeKey.parse(row['knowledge_key']! as String),
    game: row['game']! as String,
    stepIndex: row['step_index']! as int,
    dueDate: LocalDate.parse(row['due_date']! as String),
    mastered: row['mastered'] == 1,
    masteredDate: LocalDate.tryParse(row['mastered_date'] as String?),
    lastQuestionId: row['last_question_id'] as String?,
    lastWrongDate: LocalDate.tryParse(row['last_wrong_date'] as String?),
    lapses: row['lapses']! as int,
  );
}
