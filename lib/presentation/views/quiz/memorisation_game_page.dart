import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../core/services/reminder_audio.dart';
import '../../../domain/entities/quiz/memorisation.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/usecases/quiz/memorisation_usecases.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_report_button.dart';
import '../../widgets/quiz/quiz_result_banner.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../../widgets/quiz/quiz_verse_card.dart';
import 'manche_page.dart';
import 'memorisation_page.dart';
import 'quiz_loading.dart';
import 'quiz_question_view.dart';
import 'quiz_services.dart';

/// FunMemoSourate and FunMemoSuite.
class MemorisationGamePage extends StatelessWidget {
  static const String routeName = '/quiz-memorisation-jeu';

  const MemorisationGamePage({
    super.key,
    required this.arguments,
    this.services,
  });

  final MemorisationGameArguments arguments;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    final memorisation = services.memorisation!;
    return QuizLoading<(QuizSession, QuizResources, Map<int, String>)>(
      load: () async {
        final zone = arguments.zone;
        final session = zone == null
            ? await memorisation.start.resume() ??
                  (throw StateError('No memorisation game to resume'))
            : await memorisation.start(
                zone: zone,
                count: arguments.count,
                traps: arguments.traps,
              );
        return (
          session,
          await services.resources(),
          (await memorisation.load())!.names,
        );
      },
      builder: (context, value, _) => BlocProvider(
        create: (_) => QuizGameCubit(
          value.$1,
          record: services.recordAnswer,
          saveHelp: services.saveHelp,
          clock: services.clock,
        ),
        child: _MemorisationGame(
          game: MemoGame.of(value.$1),
          resources: value.$2,
          names: value.$3,
          audio: memorisation.audio(),
        ),
      ),
    );
  }
}

class _MemorisationGame extends StatefulWidget {
  const _MemorisationGame({
    required this.game,
    required this.resources,
    required this.names,
    required this.audio,
  });

  final MemoGame game;
  final QuizResources resources;
  final Map<int, String> names;
  final ReminderAudio? audio;

  @override
  State<_MemorisationGame> createState() => _MemorisationGameState();
}

class _MemorisationGameState extends State<_MemorisationGame> {
  QuizTexts get _texts => widget.resources.texts;

  String _name(int surah) => widget.names[surah] ?? quran.getSurahName(surah);

  @override
  void dispose() {
    unawaited(widget.audio?.stop());
    super.dispose();
  }

  @override
  Widget build(
    BuildContext context,
  ) => BlocListener<QuizGameCubit, QuizGameState>(
    listenWhen: (previous, current) =>
        previous.phase != current.phase &&
        current.phase == QuizGamePhase.finished,
    listener: (context, state) => Navigator.of(context).pushReplacementNamed(
      MemorisationEndPage.routeName,
      arguments: MemorisationEndArguments(state.session),
    ),
    child: PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmQuit(context);
      },
      child: QuizQuestionView(
        texts: _texts,
        verses: widget.resources.verses,
        chrome: QuizQuestionChrome(
          helpsEnabled: false,
          vibrations: widget.resources.vibrations,
          sounds: widget.resources.sounds,
          cardLabel: (_) =>
              '${memoZoneName(widget.game.zone, widget.names, _texts)} · ${_level(widget.game, _texts)}'
                  .toUpperCase(),
          cardArabic: (_) => _texts.of(QuizTextKeys.memorisationArabe),
          cardLead: _lead,
          footer: _footer,
          resultBody: _result,
        ),
        onClose: () => _confirmQuit(context),
      ),
    ),
  );

  /// The verse asked about, and the one before it for a refrain.
  Widget _lead(BuildContext context, QuizItem item) {
    final c = QuizColors.of(context);
    final link = item.link;
    final previous = item.context['previous'];
    final audio = widget.audio;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (previous != null) ...[
          Text(
            _texts.of(QuizTextKeys.memorisationVersetAvant),
            style: QuizTextStyles.poppins(size: 12.5, color: c.inkMuted),
          ),
          Text(
            quran.getVerse(link.surah, link.ayah - 1),
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: QuizTextStyles.arabic(size: 20, color: c.inkSecondary),
          ),
          Divider(color: c.border, height: 20),
        ],
        Text(
          quran.getVerse(link.surah, link.ayah),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.right,
          style: QuizTextStyles.arabic(size: 26, color: c.ink),
        ),
        if (audio != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: QuizVerseAudio(
              key: ValueKey('listen-${item.questionId}'),
              surah: link.surah,
              ayah: link.ayah,
              texts: _texts,
              audio: audio,
              tafsir: false,
            ),
          ),
      ],
    );
  }

  Widget? _footer(BuildContext context, QuizItem item) {
    final c = QuizColors.of(context);
    final key = item.context['previous'] != null
        ? QuizTextKeys.memorisationNoteRefrain
        : item.context['look_alikes'] == 'true'
        ? QuizTextKeys.memorisationNotePieges
        : item.context['format'] == MemoFormat.surah.id &&
              item.context['all_in_zone'] == 'true'
        ? QuizTextKeys.memorisationNoteZone
        : null;
    if (key == null) return null;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.halo,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        _texts.of(key),
        style: QuizTextStyles.poppins(size: 13, color: c.onNotice),
      ),
    );
  }

  Widget _result(BuildContext context, QuizGameState state, QuizItem item) {
    final c = QuizColors.of(context);
    final right = state.outcome?.isCorrect ?? false;
    final next = item.context['format'] == MemoFormat.next.id;
    final shown = '${item.link.surah}:${item.link.ayah}';
    final refs = (item.context['memo_refs'] ?? '').split(',');
    final answer = refs[item.correctIndex];
    final chosen = state.chosenIndex;

    Widget card(
      String ref,
      QuizVerseTone tone, [
      (String, Color, Color)? badge,
    ]) {
      final numbers = ref.split(':').map(int.parse).toList();
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: QuizVerseCard(
          key: ValueKey('verse-$ref'),
          surah: numbers[0],
          ayah: numbers[1],
          reference: '${_name(numbers[0])} · $ref',
          texts: _texts,
          audio: widget.audio,
          tone: tone,
          badges: [?badge],
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            key: ValueKey('result-${item.questionId}'),
            padding: QuizLayout.padding(
              context,
              const EdgeInsets.fromLTRB(20, 4, 20, 8),
            ),
            children: [
              QuizResultBanner(
                right: right,
                title: _texts.of(
                  right
                      ? QuizTextKeys.epreuveResultatBon
                      : QuizTextKeys.epreuveResultatFaux,
                ),
                text: next
                    ? _texts.of(
                        right
                            ? QuizTextKeys.memorisationSuiteBon
                            : QuizTextKeys.memorisationSuiteFaux,
                        {'ref': answer},
                      )
                    : _texts.of(
                        right
                            ? QuizTextKeys.memorisationSourateBon
                            : QuizTextKeys.memorisationSourateFaux,
                        {
                          'sourate': _name(item.link.surah),
                          'n': item.link.ayah,
                        },
                      ),
              ),
              if (next) ...[
                card(shown, QuizVerseTone.plain, (
                  _texts.of(QuizTextKeys.memorisationVersetAffiche),
                  c.greenLight,
                  c.greenInk,
                )),
                card(answer, QuizVerseTone.right, (
                  _texts.of(QuizTextKeys.memorisationVersetSuivant),
                  c.success,
                  c.onFill,
                )),
                if (!right && chosen != null)
                  card(refs[chosen], QuizVerseTone.wrong, (
                    _texts.of(QuizTextKeys.epreuveTonChoix),
                    c.error,
                    c.onFill,
                  )),
              ] else
                card(shown, QuizVerseTone.right),
              const SizedBox(height: 8),
              QuizReportButton(
                item: item,
                contentVersion: state.session.contentVersion,
                texts: _texts,
              ),
            ],
          ),
        ),
        QuizColumn(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            16 + MediaQuery.paddingOf(context).bottom,
          ),
          child: SizedBox(
            width: double.infinity,
            child: QuizPrimaryButton(
              key: const ValueKey('memo-next'),
              label: _texts.of(
                state.session.current == null
                    ? QuizTextKeys.epreuveVoirResultat
                    : QuizTextKeys.epreuveSuivante,
              ),
              onPressed: () {
                unawaited(widget.audio?.stop());
                context.read<QuizGameCubit>().next();
              },
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmQuit(BuildContext context) async {
    final session = context.read<QuizGameCubit>().state.session;
    final stop = await showQuizSheetForQuit(context, session, _texts);
    if (stop == true && context.mounted) Navigator.of(context).pop();
  }
}

String _level(MemoGame game, QuizTexts texts) => texts.of(
  game.traps
      ? QuizTextKeys.memorisationPieges
      : QuizTextKeys.memorisationNormal,
);

/// FunMemoBilan.
class MemorisationEndPage extends StatelessWidget {
  static const String routeName = '/quiz-memorisation-fin';

  const MemorisationEndPage({super.key, required this.session, this.services});

  final QuizSession session;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(MemorisationOverview, QuizTexts)>(
      load: () async => (
        (await services.memorisation!.load())!,
        await services.textsRepository.texts(),
      ),
      builder: (context, value, _) =>
          _EndView(session: session, overview: value.$1, texts: value.$2),
    );
  }
}

class _EndView extends StatelessWidget {
  const _EndView({
    required this.session,
    required this.overview,
    required this.texts,
  });

  final QuizSession session;
  final MemorisationOverview overview;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final game = MemoGame.of(session);
    final report = MemoReport.of(session, overview.catalog);
    return QuizStage.result(
      child: Scaffold(
        backgroundColor: c.background,
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    _header(context, c, game),
                    QuizColumn(
                      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            texts.of(QuizTextKeys.memorisationBilanParSourate),
                            style: QuizTextStyles.poppins(
                              size: 15,
                              weight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          for (final (
                                i,
                                MapEntry(key: surah, value: (right, total)),
                              )
                              in report.bySurah.entries.indexed)
                            QuizStep(
                              order: 3 + i,
                              child: _SurahLine(
                                name: overview.names[surah] ?? '',
                                right: right,
                                total: total,
                              ),
                            ),
                          if (report.confusions.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            QuizStep.still(
                              order: 6,
                              child: _Confusions(
                                pairs: report.confusions,
                                names: overview.names,
                                texts: texts,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Text(
                            report.mistakes == 0
                                ? texts.of(
                                    QuizTextKeys.memorisationBilanSansFaute,
                                  )
                                : report.mistakes == 1
                                ? texts.of(
                                    QuizTextKeys.memorisationBilanErreursUne,
                                  )
                                : texts.of(
                                    QuizTextKeys.memorisationBilanErreurs,
                                    {'n': report.mistakes},
                                  ),
                            style: QuizTextStyles.poppins(
                              size: 13.5,
                              color: c.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              SafeArea(
                top: false,
                child: QuizColumn(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      QuizPrimaryButton(
                        key: const ValueKey('memo-again'),
                        label: texts.of(QuizTextKeys.memorisationRecommencer),
                        onPressed: () =>
                            Navigator.of(context).pushReplacementNamed(
                              MemorisationGamePage.routeName,
                              arguments: MemorisationGameArguments(
                                zone: game.zone,
                                count: game.requested,
                                traps: game.traps,
                              ),
                            ),
                      ),
                      QuizTextButton(
                        key: const ValueKey('memo-change'),
                        label: texts.of(QuizTextKeys.memorisationChanger),
                        color: c.green,
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _header(BuildContext context, QuizColors c, MemoGame game) {
    final success = overview.success(game.zone);
    final gap = success.percent - game.before.percent;
    final verses = overview.catalog.summary(game.zone).verses;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.greenHeader, c.greenDark],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: QuizColumn(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Transform.translate(
                offset: const Offset(-12, 0),
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: c.onFill),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                ),
              ),
              Text(
                texts.of(QuizTextKeys.memorisationBilanTitre, {
                  'zone': memoZoneName(game.zone, overview.names, texts),
                  'niveau': _level(game, texts),
                }).toUpperCase(),
                style: QuizTextStyles.poppins(
                  size: 12.5,
                  weight: FontWeight.w700,
                  letterSpacing: 1,
                  color: c.gold,
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: QuizCount(
                      value: session.correctAnswers,
                      builder: (_, shown) => Text.rich(
                        TextSpan(
                          text: '$shown',
                          children: [
                            TextSpan(
                              text: ' / ${session.activeItemIndices.length}',
                              style: QuizTextStyles.poppins(
                                size: 24,
                                weight: FontWeight.w700,
                                color: c.onGreenSoft,
                              ),
                            ),
                          ],
                        ),
                        key: const ValueKey('memo-score'),
                        style: QuizTextStyles.poppins(
                          size: 46,
                          weight: FontWeight.w800,
                          color: c.onFill,
                        ),
                      ),
                    ),
                  ),
                  ExcludeSemantics(
                    child: Text(
                      texts.of(QuizTextKeys.memorisationArabe),
                      textDirection: TextDirection.rtl,
                      textScaler: TextScaler.noScaling,
                      style: QuizTextStyles.arabic(
                        size: 52,
                        color: c.goldSoft,
                      ).copyWith(height: 1.3),
                    ),
                  ),
                ],
              ),
              Text(
                [
                  texts.of(QuizTextKeys.memorisationBilanReussite, {
                    'p': success.percent,
                  }),
                  if (game.before.seen > 0 && gap > 0)
                    texts.of(QuizTextKeys.memorisationBilanEcartPlus, {
                      'n': gap,
                    }),
                  if (game.before.seen > 0 && gap < 0)
                    texts.of(QuizTextKeys.memorisationBilanEcartMoins, {
                      'n': -gap,
                    }),
                ].join(' '),
                key: const ValueKey('memo-success'),
                style: QuizTextStyles.poppins(
                  size: 14.5,
                  weight: FontWeight.w600,
                  color: c.onFill,
                ),
              ),
              Text(
                success.seen == 1
                    ? texts.of(QuizTextKeys.memorisationBilanVusUn, {
                        'total': verses,
                      })
                    : texts.of(QuizTextKeys.memorisationBilanVus, {
                        'vus': success.seen,
                        'total': verses,
                      }),
                style: QuizTextStyles.poppins(size: 13, color: c.onGreenSoft),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SurahLine extends StatelessWidget {
  const _SurahLine({
    required this.name,
    required this.right,
    required this.total,
  });

  final String name;
  final int right;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text(
              name,
              style: QuizTextStyles.poppins(size: 13.5, color: c.ink),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 5,
            child: QuizBar(
              value: right / total,
              height: 9,
              color: right == total ? c.success : c.goldDeep,
              track: c.track,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            '$right/$total',
            style: QuizTextStyles.poppins(
              size: 13.5,
              weight: FontWeight.w700,
              color: c.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _Confusions extends StatelessWidget {
  const _Confusions({
    required this.pairs,
    required this.names,
    required this.texts,
  });

  final List<(String, String)> pairs;
  final Map<int, String> names;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    Widget verse(String ref, Color fill) {
      final numbers = ref.split(':').map(int.parse).toList();
      return Container(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              quran.getVerse(numbers[0], numbers[1]),
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.right,
              style: QuizTextStyles.arabic(size: 20, color: c.ink),
            ),
            Text(
              '${names[numbers[0]]} · $ref',
              style: QuizTextStyles.poppins(size: 12, color: c.inkSecondary),
            ),
          ],
        ),
      );
    }

    return Container(
      key: const ValueKey('memo-confusions'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            texts.of(
              pairs.length == 1
                  ? QuizTextKeys.memorisationBilanConfusion
                  : QuizTextKeys.memorisationBilanConfusions,
            ),
            style: QuizTextStyles.poppins(
              size: 12.5,
              weight: FontWeight.w700,
              color: c.onError,
            ),
          ),
          for (final (i, (right, chosen)) in pairs.indexed) ...[
            SizedBox(height: i == 0 ? 10 : 18),
            verse(right, c.successBackground),
            const SizedBox(height: 6),
            verse(chosen, c.errorBackground),
          ],
        ],
      ),
    );
  }
}
