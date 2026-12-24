import 'dart:math';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/quiz/quiz_clock.dart';
import '../../../domain/entities/quiz/progress/answer_outcome.dart';
import '../../../domain/entities/quiz/progress/review_card.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/usecases/quiz/quiz_game_usecases.dart';

enum QuizGamePhase {
  /// The question waits for an answer.
  answering,

  /// An answer was touched; the others are disabled.
  submitting,

  /// The result panel is shown.
  result,

  /// Every turn is answered.
  finished,
}

class QuizGameState extends Equatable {
  final QuizSession session;

  /// The turn on screen: the current turn, or the one just answered while
  /// its result is shown.
  final QueueEntry? entry;

  final QuizGamePhase phase;

  /// Helps used on the turn on screen.
  final HelpUsage help;

  /// Choice touched, while submitting or showing the result.
  final int? chosenIndex;

  final AnswerOutcome? outcome;

  /// Review card after the answer, for « revient demain ».
  final ReviewCard? card;

  final String? error;

  const QuizGameState({
    required this.session,
    required this.entry,
    required this.phase,
    this.help = HelpUsage.none,
    this.chosenIndex,
    this.outcome,
    this.card,
    this.error,
  });

  QuizItem? get item => entry == null ? null : session.items[entry!.itemIndex];

  /// 1-based number of the turn on screen.
  int get number {
    final entry = this.entry;
    if (entry == null) return session.queue.length;
    final index = session.queue.indexOf(entry);
    return (index < 0 ? session.position : index) + 1;
  }

  QuizGameState copyWith({
    QuizSession? session,
    QueueEntry? entry,
    QuizGamePhase? phase,
    HelpUsage? help,
    int? Function()? chosenIndex,
    AnswerOutcome? Function()? outcome,
    ReviewCard? Function()? card,
    String? Function()? error,
  }) => QuizGameState(
    session: session ?? this.session,
    entry: entry ?? this.entry,
    phase: phase ?? this.phase,
    help: help ?? this.help,
    chosenIndex: chosenIndex != null ? chosenIndex() : this.chosenIndex,
    outcome: outcome != null ? outcome() : this.outcome,
    card: card != null ? card() : this.card,
    error: error != null ? error() : this.error,
  );

  @override
  List<Object?> get props => [
    session,
    entry,
    phase,
    help,
    chosenIndex,
    outcome,
    card,
    error,
  ];
}

/// The question engine of a game. It plays the turns of a [QuizSession]
/// and knows nothing about stories or revisions: what to send to the
/// revision and whether helps are allowed come from the session's params.
class QuizGameCubit extends Cubit<QuizGameState> {
  final RecordAnswerUseCase _record;
  final SaveHelpUseCase _saveHelp;
  final QuizClock _clock;
  final Random _random;
  DateTime? _shownAt;

  QuizGameCubit(
    QuizSession session, {
    required RecordAnswerUseCase record,
    required SaveHelpUseCase saveHelp,
    required QuizClock clock,
    Random? random,
  }) : _record = record,
       _saveHelp = saveHelp,
       _clock = clock,
       _random = random ?? Random(),
       super(
         QuizGameState(
           session: session,
           entry: session.current,
           phase: session.current == null
               ? QuizGamePhase.finished
               : QuizGamePhase.answering,
           help: session.pendingHelp,
         ),
       ) {
    _shownAt = _clock.now();
  }

  bool get _canHelp =>
      state.phase == QuizGamePhase.answering &&
      state.session.params.helpsAllowed;

  /// « Retirer une réponse »: takes away one wrong answer at random, once
  /// per question. Saved at once, so a resume keeps it.
  Future<void> removeAnswer() async {
    final item = state.item;
    if (!_canHelp || item == null || state.help.removedChoice != null) return;
    final wrong = [
      for (var i = 0; i < item.choices.length; i++)
        if (!item.choices[i].correct) i,
    ];
    if (wrong.isEmpty) return;
    final help = state.help.withRemovedChoice(
      wrong[_random.nextInt(wrong.length)],
    );
    emit(state.copyWith(help: help));
    await _saveHelp(state.session.id, help);
  }

  /// « Voir le verset »: the answer then counts « avec un indice ».
  Future<void> showVerse() async {
    final item = state.item;
    if (!_canHelp || item?.hint == null || state.help.verseShown) return;
    final help = state.help.withVerseShown();
    emit(state.copyWith(help: help));
    await _saveHelp(state.session.id, help);
  }

  /// Records the touched answer. Only the first touch counts: the answers
  /// are disabled as soon as one is touched.
  ///
  /// It is saved at once; its result waits for the end of [suspense].
  Future<void> answer(int choiceIndex, {Future<void>? suspense}) async {
    if (state.help.removedChoice == choiceIndex) return;
    await _submit(choiceIndex, suspense);
  }

  /// The time ran out: a mistake without a choice. Nothing when an answer
  /// was touched first.
  Future<void> timeOut() => _submit(null);

  /// Leaves [away] out of the time of the question on screen (the app was
  /// in the background).
  void ignoreTime(Duration away) => _shownAt = _shownAt?.add(away);

  Future<void> _submit(int? choiceIndex, [Future<void>? suspense]) async {
    final entry = state.entry;
    if (state.phase != QuizGamePhase.answering || entry == null) return;
    emit(
      state.copyWith(
        phase: QuizGamePhase.submitting,
        chosenIndex: () => choiceIndex,
        error: () => null,
      ),
    );
    final shownAt = _shownAt;
    try {
      final result = await _record(
        sessionId: state.session.id,
        entry: entry,
        chosenIndex: choiceIndex,
        durationMs: shownAt == null
            ? null
            : _clock.now().difference(shownAt).inMilliseconds,
      );
      if (suspense != null) await suspense;
      if (isClosed) return;
      emit(
        state.copyWith(
          session: result.session,
          phase: QuizGamePhase.result,
          outcome: () => result.outcome,
          card: () => result.card,
        ),
      );
    } catch (e) {
      if (isClosed) return;
      emit(
        state.copyWith(
          phase: QuizGamePhase.answering,
          chosenIndex: () => null,
          error: () => '$e',
        ),
      );
    }
  }

  /// « Continuer »: the next turn, or the end of the game.
  void next() {
    if (state.phase != QuizGamePhase.result) return;
    final session = state.session;
    final entry = session.current;
    _shownAt = _clock.now();
    emit(
      QuizGameState(
        session: session,
        entry: entry ?? state.entry,
        phase: entry == null ? QuizGamePhase.finished : QuizGamePhase.answering,
        help: session.pendingHelp,
      ),
    );
  }
}
