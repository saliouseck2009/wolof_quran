import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/quiz_arguments.dart';
import '../../../domain/entities/quiz/mastery.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/usecases/quiz/collection_usecases.dart';
import '../../../domain/usecases/quiz/mastery_usecases.dart';
import '../../../domain/usecases/quiz/numbers_usecases.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/mastery_widgets.dart';
import '../../widgets/quiz/number_keypad.dart';
import '../../widgets/quiz/quiz_report_button.dart';
import '../../widgets/quiz/quiz_verse_card.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/surah_number_card.dart';
import 'collection_page.dart';
import 'manche_page.dart';
import 'mastery_game_page.dart';
import 'mastery_texts.dart';
import 'numbers_discover_page.dart';
import 'numbers_texts.dart';
import 'quiz_loading.dart';
import 'quiz_question_view.dart';
import 'quiz_services.dart';

/// Where to go for what the collection has to do next, null when nothing
/// waits today.
(String route, Object arguments)? numbersNextRoute(
  SurahCollection collection,
) => switch (collection.next) {
  MasteryNextKind.confirm => (
    NumbersGamePage.routeName,
    const NumbersGameArguments.confirmation(),
  ),
  MasteryNextKind.check => (
    NumbersGamePage.routeName,
    const NumbersGameArguments.upkeep(),
  ),
  MasteryNextKind.discover => (
    NumbersDiscoverPage.routeName,
    NumberGroupArguments(collection.openGroup!.group),
  ),
  MasteryNextKind.practise => (
    NumbersGamePage.routeName,
    NumbersGameArguments.practice(collection.openGroup!.group),
  ),
  MasteryNextKind.comeBack || MasteryNextKind.done => null,
};

class _Game {
  final QuizSession? session;
  final QuizResources resources;
  final SurahCollection collection;
  final MasteryStage stage;

  /// The group learned; null for a confirmation or a check.
  final NumberGroup? group;

  const _Game({
    required this.session,
    required this.resources,
    required this.collection,
    required this.stage,
    required this.group,
  });

  QuizTexts get texts => resources.texts;
}

/// The questions about the numbers of the surahs: four choices to learn
/// them, the number to type to confirm them.
class NumbersGamePage extends StatelessWidget {
  static const String routeName = '/quiz-numeros-jeu';

  const NumbersGamePage({super.key, required this.arguments, this.services});

  final NumbersGameArguments arguments;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    final numbers = services.numbers!;
    return QuizLoading<_Game>(
      load: () async => _Game(
        session: await switch (arguments.stage) {
          MasteryStage.practice => numbers.start.practice(arguments.group!),
          MasteryStage.confirmation => numbers.start.confirm(),
          MasteryStage.upkeep => numbers.start.check(),
        },
        resources: await services.resources(),
        collection: (await services.collection!())!,
        stage: arguments.stage,
        group: arguments.group,
      ),
      builder: (context, game, _) {
        final session = game.session;
        if (session == null) return const NothingToAsk();
        return BlocProvider(
          create: (_) => QuizGameCubit(
            session,
            record: numbers.record,
            saveHelp: services.saveHelp,
            clock: services.clock,
          ),
          child: _NumbersGame(game: game),
        );
      },
    );
  }
}

class _NumbersGame extends StatelessWidget {
  const _NumbersGame({required this.game});

  final _Game game;

  QuizTexts get _texts => game.texts;

  String _learned(QuizSession session) => numbersLearnedText(
    _texts,
    learnedInGame(session, game.group!.length),
    game.group!.length,
  );

  @override
  Widget build(BuildContext context) =>
      BlocListener<QuizGameCubit, QuizGameState>(
        listenWhen: (previous, current) =>
            previous.phase != current.phase &&
            current.phase == QuizGamePhase.finished,
        listener: (context, state) =>
            Navigator.of(context).pushReplacementNamed(
              NumbersEndPage.routeName,
              arguments: NumbersEndArguments(state.session),
            ),
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _confirmQuit(context);
          },
          child: QuizQuestionView(
            texts: _texts,
            verses: game.resources.verses,
            chrome: QuizQuestionChrome(
              helpsEnabled: false,
              vibrations: game.resources.vibrations,
              sounds: game.resources.sounds,
              cardLabel: (_) => switch (game.stage) {
                MasteryStage.practice => numberGroupText(_texts, game.group!),
                MasteryStage.confirmation => _texts.of(
                  QuizTextKeys.numerosCarteConfirmation,
                ),
                MasteryStage.upkeep => _texts.of(
                  QuizTextKeys.numerosCarteVerification,
                ),
              },
              // Its Arabic name would give away the name to find.
              cardArabic: (item) =>
                  item.context['format'] == MasteryDirection.forward.id
                  ? quran.getSurahNameArabic(item.link.surah)
                  : _texts.of(QuizTextKeys.collectionQuestionArabe),
              progress: game.group == null ? null : _progress,
              answers: _keypad,
              resultBody: _result,
            ),
            onClose: () => _confirmQuit(context),
          ),
        ),
      );

  Widget _progress(BuildContext context, QuizGameState state) =>
      MasteryGameProgress(
        key: const ValueKey('mastery-progress'),
        learned: learnedInGame(state.session, game.group!.length),
        total: game.group!.length,
        text: _learned(state.session),
      );

  Widget? _keypad(BuildContext context, QuizGameState state, QuizItem item) =>
      NumberItems.isTyped(item)
      ? NumberKeypad(
          key: ValueKey('keypad-${state.number}'),
          max: item.choices.length,
          hint: _texts.of(QuizTextKeys.numerosSaisieAide),
          eraseLabel: _texts.of(QuizTextKeys.numerosSaisieEffacer),
          submitLabel: _texts.of(QuizTextKeys.numerosSaisieValider),
          onSubmit: state.phase == QuizGamePhase.answering
              ? (number) => context.read<QuizGameCubit>().answer(number - 1)
              : null,
        )
      : null;

  /// What the answer changed.
  String _consequence(QuizGameState state, QuizItem item, bool right) {
    final session = state.session;
    return switch (game.stage) {
      MasteryStage.practice when right =>
        session.queue
                .skip(session.position)
                .any(
                  (entry) =>
                      session.items[entry.itemIndex].knowledgeKey ==
                      item.knowledgeKey,
                )
            ? _texts.of(QuizTextKeys.numerosBonEncore)
            : _texts.of(QuizTextKeys.numerosBonSu),
      MasteryStage.confirmation when right => _texts.of(
        QuizTextKeys.numerosBonConfirme,
        {'sourate': game.collection.of(item.link.surah).name},
      ),
      MasteryStage.upkeep when right => _texts.of(
        QuizTextKeys.maitriseBonVerifie,
      ),
      MasteryStage.practice => _texts.of(QuizTextKeys.numerosFauxExercice),
      MasteryStage.confirmation => _texts.of(QuizTextKeys.numerosFauxConfirme),
      MasteryStage.upkeep => _texts.of(QuizTextKeys.numerosFauxVerifie),
    };
  }

  /// The surah asked, then the one answered by mistake.
  Widget _result(BuildContext context, QuizGameState state, QuizItem item) {
    final right = state.outcome?.isCorrect ?? false;
    final chosen = state.chosenIndex;

    Widget card(int number, QuizVerseTone tone, QuizTextKey badge) {
      final surah = game.collection.of(number);
      return SurahNumberCard(
        key: ValueKey('number-$number'),
        surah: number,
        name: surah.name,
        meaning: surah.meaning,
        tone: tone,
        badge: _texts.of(badge),
      );
    }

    return MasteryAnswer(
      key: ValueKey('result-${state.number}'),
      right: right,
      title: _texts.of(
        right
            ? QuizTextKeys.epreuveResultatBon
            : QuizTextKeys.epreuveResultatFaux,
      ),
      text: _consequence(state, item, right),
      cards: [
        card(
          item.link.surah,
          QuizVerseTone.right,
          QuizTextKeys.epreuveBonneReponse,
        ),
        if (!right && chosen != null)
          card(
            NumberItems.surahOf(item, chosen),
            QuizVerseTone.wrong,
            QuizTextKeys.epreuveTonChoix,
          ),
      ],
      report: QuizReportButton(
        item: item,
        contentVersion: state.session.contentVersion,
        texts: _texts,
      ),
      continueLabel: _texts.of(
        state.session.current == null
            ? QuizTextKeys.epreuveVoirResultat
            : QuizTextKeys.epreuveSuivante,
      ),
      onContinue: () => context.read<QuizGameCubit>().next(),
    );
  }

  Future<void> _confirmQuit(BuildContext context) async {
    final session = context.read<QuizGameCubit>().state.session;
    final stop = await showQuizSheetForQuit(
      context,
      session,
      _texts,
      progress: game.group == null ? null : _learned(session),
      continueLabel: _texts.of(QuizTextKeys.maitriseFinContinuer),
    );
    if (stop == true && context.mounted) Navigator.of(context).pop();
  }
}

/// The end of a game about the numbers: a group learned, the surahs won, or
/// a check.
class NumbersEndPage extends StatelessWidget {
  static const String routeName = '/quiz-numeros-fin';

  const NumbersEndPage({super.key, required this.session, this.services});

  final QuizSession session;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(SurahCollection, QuizTexts)>(
      load: () async => (
        (await services.collection!())!,
        await services.textsRepository.texts(),
      ),
      builder: (context, value, _) =>
          _report(context, collection: value.$1, texts: value.$2),
    );
  }

  /// The surahs answered right, or wrong, in order.
  List<int> _surahs({required bool right}) => [
    for (final answer in session.answers)
      if (answer.outcome.isCorrect == right)
        session.items[answer.itemIndex].link.surah,
  ]..sort();

  Widget _report(
    BuildContext context, {
    required SurahCollection collection,
    required QuizTexts texts,
  }) {
    final stage = session.kind.masteryStage!;
    final group = StartNumbersUseCase.groupOf(session.ref);
    final missed = _surahs(right: false);
    final won = _surahs(right: true);
    final (String title, String text) = switch (stage) {
      MasteryStage.practice => (
        numberGroupLearnedText(texts, group!),
        texts.of(QuizTextKeys.numerosFinGroupeTexte),
      ),
      MasteryStage.confirmation => (
        surahsWonText(texts, won.length),
        collectionCountText(texts, collection),
      ),
      MasteryStage.upkeep => (
        texts.of(
          missed.isEmpty
              ? QuizTextKeys.maitriseFinVerifiesTitre
              : QuizTextKeys.maitriseRafraichir,
        ),
        checkedText(texts, won.length, session.answers.length),
      ),
    };
    final next = numbersNextRoute(collection);
    // A check only leads to another when more numbers wait.
    final goesOn =
        next != null &&
        (stage != MasteryStage.upkeep ||
            collection.next == MasteryNextKind.check);
    return MasteryReport(
      // An exercise ends with everything learned.
      success: stage == MasteryStage.practice || missed.isEmpty,
      celebrates: stage == MasteryStage.confirmation && won.isNotEmpty,
      title: title,
      text: text,
      details: [
        if (stage != MasteryStage.upkeep)
          MasteryReportBar(
            learned: collection.learned / collection.total,
            confirmed: collection.confirmed / collection.total,
            text: numbersLearnedText(
              texts,
              collection.learned,
              collection.total,
            ),
          ),
        if (stage == MasteryStage.confirmation && won.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 22),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final (i, surah) in won.indexed)
                  SizedBox.square(
                    dimension: 54,
                    child: QuizFlip(
                      order: 5 + i,
                      back: SurahCell.unknown(
                        surah: collection.of(surah),
                        texts: texts,
                      ),
                      child: SurahCell(
                        surah: collection.of(surah),
                        texts: texts,
                        onTap: null,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        if (stage != MasteryStage.practice && missed.isNotEmpty) ...[
          MasteryReportTitle(
            texts.of(
              stage == MasteryStage.confirmation
                  ? QuizTextKeys.maitriseFinReapprendre
                  : QuizTextKeys.numerosFinDemain,
            ),
          ),
          for (final surah in missed)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: SurahNumberCard(
                surah: surah,
                name: collection.of(surah).name,
                meaning: collection.of(surah).meaning,
              ),
            ),
        ],
      ],
      goOn: goesOn
          ? (
              texts.of(switch (collection.next) {
                MasteryNextKind.discover || MasteryNextKind.practise
                    when stage == MasteryStage.practice =>
                  QuizTextKeys.numerosFinGroupeSuivant,
                MasteryNextKind.practise
                    when collection.openGroup!.group.surahs.any(
                      missed.contains,
                    ) =>
                  QuizTextKeys.numerosFinReapprendreBouton,
                _ => QuizTextKeys.maitriseFinContinuer,
              }),
              () => Navigator.of(
                context,
              ).pushReplacementNamed(next.$1, arguments: next.$2),
            )
          : null,
      backLabel: texts.of(QuizTextKeys.numerosFinRetour),
    );
  }
}
