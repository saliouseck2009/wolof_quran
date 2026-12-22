import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/mushaf_arguments.dart';
import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/recit_overview_usecase.dart';
import '../../widgets/quiz/quiz_status_bar.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../mushaf_page.dart';
import 'manche_page.dart';
import 'quiz_counted_texts.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

/// FunRecitNew (never played) and FunRecit (started): the rounds of a
/// story, their stars and locks, and its surahs.
class RecitPage extends StatelessWidget {
  static const String routeName = '/quiz-recit';

  final String recitId;
  final QuizServices? services;

  const RecitPage({super.key, required this.recitId, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(RecitOverview, QuizTexts, bool)>(
      reloadOnReturn: true,
      load: () async {
        final overview = await services.recitOverview(recitId);
        final catalog = await services.recits.catalog();
        final dailyIds = await services.progress.dailyQuestionIdsAnswered();
        final seenInDaily = dailyIds.any(
          (id) => catalog.question(id)?.character == overview.recit.character,
        );
        return (overview, await services.textsRepository.texts(), seenInDaily);
      },
      builder: (context, value, _) => _RecitView(
        overview: value.$1,
        texts: value.$2,
        seenInDaily: value.$3,
      ),
    );
  }
}

class _RecitView extends StatelessWidget {
  final RecitOverview overview;
  final QuizTexts texts;

  /// A question of this story was the question of a day already.
  final bool seenInDaily;

  const _RecitView({
    required this.overview,
    required this.texts,
    required this.seenInDaily,
  });

  Future<void> _play(BuildContext context, String mancheId) => Navigator.of(
    context,
  ).pushNamed(MancheGamePage.routeName, arguments: MancheArguments(mancheId));

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final recit = overview.recit;
    final next = overview.next;
    return Scaffold(
      backgroundColor: c.background,
      body: QuizStatusBar(
        color: c.green,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _Header(overview: overview, texts: texts, seenInDaily: seenInDaily),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: Column(
                children: [
                  for (var i = 0; i < overview.manches.length; i++)
                    _MancheRow(
                      key: ValueKey(overview.manches[i].manche.id),
                      round: overview.manches[i],
                      isNext: overview.manches[i] == next,
                      isLast: i == overview.manches.length - 1,
                      texts: texts,
                      playLabel: overview.notStarted
                          ? texts.of(QuizTextKeys.jeuxCommencerRecit)
                          : texts.of(QuizTextKeys.jeuxJouerManche, {
                              'm': overview.manches[i].manche.number,
                            }),
                      onPlay: () =>
                          _play(context, overview.manches[i].manche.id),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    texts.of(QuizTextKeys.jeuxLireDansSourates),
                    style: QuizTextStyles.poppins(
                      size: 14,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final surah in recit.surahs)
                        ActionChip(
                          key: ValueKey('surah-$surah'),
                          backgroundColor: c.surface,
                          side: BorderSide(color: c.border, width: 1.5),
                          shape: const StadiumBorder(),
                          label: Text(
                            '$surah · ${quran.getSurahName(surah)}',
                            style: QuizTextStyles.poppins(
                              size: 13,
                              weight: FontWeight.w600,
                              color: c.ink,
                            ),
                          ),
                          onPressed: () => Navigator.of(context).pushNamed(
                            MushafPage.routeName,
                            arguments: MushafArguments(
                              initialPage: quran.getPageNumber(surah, 1),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final RecitOverview overview;
  final QuizTexts texts;
  final bool seenInDaily;

  const _Header({
    required this.overview,
    required this.texts,
    required this.seenInDaily,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final recit = overview.recit;
    final total = overview.manches.length;
    final progress = recit.maxStars == 0
        ? 0.0
        : overview.stars / recit.maxStars;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.green, c.greenDark],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(Icons.arrow_back_ios_new_rounded, color: c.surface),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              ),
              Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                texts
                                    .of(QuizTextKeys.jeuxRecitLabel)
                                    .toUpperCase(),
                                style: QuizTextStyles.poppins(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: c.goldSoft,
                                ),
                              ),
                              Text(
                                recit.character,
                                style: QuizTextStyles.poppins(
                                  size: 28,
                                  weight: FontWeight.w700,
                                  color: c.surface,
                                ),
                              ),
                              Text(
                                recitSummaryText(
                                  texts,
                                  total,
                                  recit.questionCount,
                                ),
                                style: QuizTextStyles.poppins(
                                  size: 14,
                                  color: c.onGreenSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 170),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              recit.nameAr,
                              textDirection: TextDirection.rtl,
                              style: QuizTextStyles.arabic(
                                size: 56,
                                color: c.goldSoft,
                              ).copyWith(height: 1.2),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (overview.notStarted) ...[
                      Text(
                        texts.of(QuizTextKeys.etatsVidesRecitPasCommence, {
                          'n': recit.maxStars,
                        }),
                        style: QuizTextStyles.poppins(
                          size: 13,
                          weight: FontWeight.w600,
                          color: c.goldSoft,
                        ),
                      ),
                      if (seenInDaily) ...[
                        const SizedBox(height: 4),
                        Text(
                          texts.of(QuizTextKeys.etatsVidesRecitVuQdj),
                          style: QuizTextStyles.poppins(
                            size: 13,
                            color: c.onGreenSoft,
                          ),
                        ),
                      ],
                    ] else ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                          color: c.gold,
                          backgroundColor: c.surface.withValues(alpha: 0.2),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        texts.of(QuizTextKeys.jeuxRecitProgression, {
                          'm': overview.finishedCount,
                          'total': total,
                          'n': overview.stars,
                          'max': recit.maxStars,
                        }),
                        style: QuizTextStyles.poppins(
                          size: 13,
                          color: c.onGreenSoft,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MancheRow extends StatelessWidget {
  final MancheOverview round;
  final bool isNext;
  final bool isLast;
  final QuizTexts texts;
  final String playLabel;
  final VoidCallback onPlay;

  const _MancheRow({
    super.key,
    required this.round,
    required this.isNext,
    required this.isLast,
    required this.texts,
    required this.playLabel,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final manche = round.manche;
    final locked = !round.unlocked;
    final stars = round.bestStars;

    final Widget marker = round.finished
        ? CircleAvatar(
            radius: 22,
            backgroundColor: c.green,
            child: Icon(Icons.check_rounded, color: c.surface),
          )
        : CircleAvatar(
            radius: 22,
            backgroundColor: locked ? c.track : c.gold,
            child: Text(
              '${manche.number}',
              style: QuizTextStyles.poppins(
                weight: FontWeight.w700,
                color: locked ? c.inkSecondary : c.goldInk,
              ),
            ),
          );

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 44,
            child: Column(
              children: [
                marker,
                if (!isLast)
                  Expanded(child: Container(width: 2, color: c.track)),
              ],
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: locked ? c.disabled : c.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: isNext && !locked
                      ? Border.all(color: c.gold, width: 2)
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            texts.of(QuizTextKeys.jeuxMancheEntete, {
                              'm': manche.number,
                              'n': manche.questionCount,
                            }).toUpperCase(),
                            style: QuizTextStyles.poppins(
                              size: 12,
                              weight: FontWeight.w700,
                              color: c.onGold,
                            ),
                          ),
                        ),
                        if (stars != null)
                          Row(
                            key: const ValueKey('stars'),
                            children: [
                              for (var s = 1; s <= 3; s++)
                                Icon(
                                  s <= stars
                                      ? Icons.star_rounded
                                      : Icons.star_outline_rounded,
                                  size: 18,
                                  color: c.goldDeep,
                                ),
                            ],
                          )
                        else if (locked)
                          Flexible(
                            child: Text(
                              texts.of(
                                QuizTextKeys.etatsVidesMancheVerrouillee,
                                {'m': manche.number - 1},
                              ),
                              style: QuizTextStyles.poppins(
                                size: 12,
                                color: c.inkSecondary,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      manche.title,
                      style: QuizTextStyles.poppins(
                        size: 17,
                        weight: FontWeight.w700,
                        color: locked ? c.inkSecondary : c.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      manche.hook,
                      style: QuizTextStyles.poppins(
                        size: 13.5,
                        color: c.inkSecondary,
                        height: 1.4,
                      ),
                    ),
                    if (!locked && (isNext || round.finished)) ...[
                      const SizedBox(height: 12),
                      if (isNext)
                        QuizPrimaryButton(
                          key: ValueKey('play-${manche.id}'),
                          label: playLabel,
                          icon: Icons.play_arrow_rounded,
                          onPressed: onPlay,
                        )
                      else
                        QuizTextButton(
                          key: ValueKey('replay-${manche.id}'),
                          label: texts.of(QuizTextKeys.jeuxJouerManche, {
                            'm': manche.number,
                          }),
                          color: c.green,
                          onPressed: onPlay,
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
