import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/devine_catalog.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../widgets/quiz/medal_coin.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/quiz_problem.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'devine_level_name.dart';

/// Where the series left the player between two levels of Devine.
class DevineLevelResult {
  const DevineLevelResult({
    required this.previousRecord,
    required this.playedLevel,
    required this.nextLevel,
    required this.qualifyingStreak,
    required this.promotionScore,
  });

  /// Best score of the played level before this series.
  final int previousRecord;
  final String playedLevel;

  /// Level of the next series.
  final String nextLevel;

  /// Strong series in a row, this one included.
  final int qualifyingStreak;

  /// Right answers a strong series needs.
  final int promotionScore;
}

/// The end of a Devine series: the score, the surahs found and missed, the
/// way to the next level and the excerpts to take again.
class DevineEndView extends StatelessWidget {
  const DevineEndView({
    super.key,
    required this.texts,
    required this.session,
    required this.listening,
    required this.level,
    required this.onReplay,
    required this.onNewSeries,
    required this.onClose,
    this.error,
  });

  final QuizTexts texts;
  final QuizSession session;
  final bool listening;

  /// Null until the series is recorded.
  final DevineLevelResult? level;

  /// « Relire » or « Réécouter » a missed excerpt.
  final void Function(QuizItem item) onReplay;

  /// Null until the series is recorded: the level of the next one depends
  /// on it.
  final VoidCallback? onNewSeries;
  final VoidCallback onClose;
  final String? error;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final outcomes = session.firstOutcomes;
    final total = session.items.length;
    var score = 0;
    var streak = 0;
    var bestStreak = 0;
    for (final outcome in outcomes) {
      final right = outcome?.isCorrect ?? false;
      if (right) score++;
      streak = right ? streak + 1 : 0;
      bestStreak = math.max(bestStreak, streak);
    }
    final missed = [
      for (final (i, item) in session.items.indexed)
        if (!(outcomes[i]?.isCorrect ?? false)) (i, item),
    ];
    final record = level?.previousRecord;

    return QuizStage.result(
      // The record comes a little after the page.
      celebrates: true,
      child: Scaffold(
        backgroundColor: c.greenDark,
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [c.greenHeader, c.greenDark],
                stops: const [0, 0.6],
              ),
            ),
            child: SafeArea(
              child: Column(
                children: [
                  Expanded(
                    child: ListView(
                      key: const ValueKey('devine-end'),
                      padding: QuizLayout.padding(
                        context,
                        const EdgeInsets.fromLTRB(20, 20, 20, 16),
                      ),
                      children: [
                        SurahConfetti(
                          shown: record != null,
                          falls: record != null && score > record,
                          child: Column(
                            children: [
                              Text(
                                texts
                                    .of(QuizTextKeys.devineFinEntete)
                                    .toUpperCase(),
                                textAlign: TextAlign.center,
                                style: QuizTextStyles.poppins(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  letterSpacing: 1.2,
                                  color: c.goldSoft,
                                ),
                              ),
                              const SizedBox(height: 16),
                              QuizStep.pop(
                                order: 0,
                                child: _ScoreCoin(score: score, total: total),
                              ),
                              const SizedBox(height: 18),
                              QuizStep(
                                order: 2,
                                child: Text(
                                  texts.of(QuizTextKeys.devineFinTitre),
                                  textAlign: TextAlign.center,
                                  style: QuizTextStyles.poppins(
                                    size: 27,
                                    weight: FontWeight.w800,
                                    color: c.onFill,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (record != null && math.max(record, score) > 0)
                              _Pill(
                                icon: Icons.emoji_events_outlined,
                                label: score > record
                                    ? texts.of(
                                        QuizTextKeys.bilansDefiNouveauRecord,
                                      )
                                    : score == record
                                    ? texts.of(
                                        QuizTextKeys.devineFinRecordEgale,
                                      )
                                    : texts.of(QuizTextKeys.devineFinRecord, {
                                        'score': record,
                                        'total': total,
                                      }),
                                background: c.gold.withValues(alpha: 0.2),
                                foreground: c.goldSoft,
                              ),
                            if (bestStreak >= 2)
                              _Pill(
                                icon: Icons.local_fire_department_rounded,
                                label: texts.of(QuizTextKeys.devineFinSerieX, {
                                  'n': bestStreak,
                                }),
                                background: c.streakBackground,
                                foreground: c.onStreak,
                              ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        for (var row = 0; row < total; row += 5) ...[
                          if (row > 0) const SizedBox(height: 12),
                          Row(
                            children: [
                              for (var i = row; i < row + 5; i++) ...[
                                if (i > row) const SizedBox(width: 9),
                                Expanded(
                                  child: i < total
                                      ? QuizStep.pop(
                                          order: 3 + i ~/ 2,
                                          child: _SurahResult(
                                            surah: session.items[i].link.surah,
                                            found:
                                                outcomes[i]?.isCorrect ?? false,
                                            texts: texts,
                                          ),
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ],
                            ],
                          ),
                        ],
                        if (level case final level?)
                          _LevelProgress(
                            level: level,
                            score: score,
                            total: total,
                            texts: texts,
                          ),
                        if (missed.isNotEmpty) ...[
                          const SizedBox(height: 22),
                          Text(
                            texts.of(
                              listening
                                  ? QuizTextKeys.devineFinRevoir
                                  : QuizTextKeys.devineFinRelireTitre,
                            ),
                            style: QuizTextStyles.poppins(
                              size: 15,
                              weight: FontWeight.w700,
                              color: c.goldSoft,
                            ),
                          ),
                          const SizedBox(height: 10),
                          _missedCards(context, missed),
                        ],
                        if (error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: QuizProblemLine(color: c.errorBackground),
                          ),
                      ],
                    ),
                  ),
                  QuizColumn(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                    child: Column(
                      children: [
                        QuizPrimaryButton(
                          key: const ValueKey('devine-again'),
                          label: texts.of(QuizTextKeys.devineFinNouvelleSerie),
                          icon: Icons.play_arrow_rounded,
                          tone: QuizButtonTone.gold,
                          onPressed: onNewSeries,
                        ),
                        const SizedBox(height: 6),
                        QuizTextButton(
                          key: const ValueKey('devine-home'),
                          label: texts.of(QuizTextKeys.bilansRetourQuiz),
                          color: c.onFill,
                          onPressed: onClose,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Two by two, or one per line with a large font.
  Widget _missedCards(BuildContext context, List<(int, QuizItem)> missed) {
    final columns = MediaQuery.textScalerOf(context).scale(10) > 13 ? 1 : 2;
    return Column(
      children: [
        for (var row = 0; row < missed.length; row += columns) ...[
          if (row > 0) const SizedBox(height: 10),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = row; i < row + columns; i++) ...[
                  if (i > row) const SizedBox(width: 10),
                  Expanded(
                    child: i < missed.length
                        ? _MissedCard(
                            key: ValueKey('devine-missed-${missed[i].$1}'),
                            item: missed[i].$2,
                            chosen: _chosenSurah(missed[i].$1),
                            listening: listening,
                            texts: texts,
                            onReplay: () => onReplay(missed[i].$2),
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// The surah chosen instead, from « 66 · At Tahrim ».
  int? _chosenSurah(int itemIndex) {
    final answer = session.answers
        .where((a) => a.itemIndex == itemIndex && a.attempt == 1)
        .firstOrNull;
    if (answer == null) return null;
    final text = session.items[itemIndex].choices[answer.chosenIndex].text;
    return int.tryParse(text.split(' · ').first);
  }
}

/// « 5/10 » on a gold coin in relief.
class _ScoreCoin extends StatelessWidget {
  const _ScoreCoin({required this.score, required this.total});

  final int score;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      width: 112,
      height: 112,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.gold,
        shape: BoxShape.circle,
        border: Border.all(color: c.halo, width: 5),
        boxShadow: [BoxShadow(color: c.goldShadow, offset: const Offset(0, 6))],
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: QuizCount(
          value: score,
          builder: (_, shown) => Text.rich(
            key: const ValueKey('devine-score'),
            TextSpan(
              children: [
                TextSpan(text: '$shown'),
                TextSpan(
                  text: '/$total',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            style: QuizTextStyles.poppins(
              size: 44,
              weight: FontWeight.w800,
              color: c.goldInk,
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: foreground),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: QuizTextStyles.poppins(
              size: 13,
              weight: FontWeight.w700,
              color: foreground,
            ),
          ),
        ),
      ],
    ),
  );
}

/// A surah of the series: its Arabic name, its number, found or missed.
class _SurahResult extends StatelessWidget {
  const _SurahResult({
    required this.surah,
    required this.found,
    required this.texts,
  });

  final int surah;
  final bool found;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Semantics(
      container: true,
      label: texts.of(
        found
            ? QuizTextKeys.devineFinCaseTrouvee
            : QuizTextKeys.devineFinCaseRatee,
        {'sourate': quran.getSurahName(surah)},
      ),
      excludeSemantics: true,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 58,
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(5, 6, 5, 6),
            decoration: BoxDecoration(
              color: found
                  ? c.onFill.withValues(alpha: 0.12)
                  : c.error.withValues(alpha: 0.32),
              borderRadius: BorderRadius.circular(14),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                children: [
                  Text(
                    quran.getSurahNameArabic(surah),
                    textDirection: TextDirection.rtl,
                    style: QuizTextStyles.arabic(
                      size: 19,
                      color: found ? c.goldSoft : QuizColors.coralPale,
                    ).copyWith(height: 1.35),
                  ),
                  Text(
                    '$surah',
                    style: QuizTextStyles.poppins(
                      size: 11.5,
                      color: c.onGreenSoft,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: -6,
            right: -5,
            child: CircleAvatar(
              radius: 10,
              backgroundColor: found ? c.success : c.error,
              child: Icon(
                found ? Icons.check_rounded : Icons.close_rounded,
                size: 14,
                color: c.onFill,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// « Vers le niveau moyen 5 / 8 », and what is left to do.
class _LevelProgress extends StatelessWidget {
  const _LevelProgress({
    required this.level,
    required this.score,
    required this.total,
    required this.texts,
  });

  final DevineLevelResult level;
  final int score;
  final int total;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final played = devineLevels.indexOf(level.playedLevel);
    final next = devineLevels.indexOf(level.nextLevel);
    final goal = level.promotionScore;
    // The last level leads nowhere: no bar.
    if (next == played && played == devineLevels.length - 1) {
      return const SizedBox.shrink();
    }
    final title = next > played
        ? texts.of(QuizTextKeys.devineFinNiveauGagne, {
            'niveau': devineLevelInText(texts, level.nextLevel),
          })
        : next < played
        ? texts.of(QuizTextKeys.devineFinNiveauRetour, {
            'niveau': devineLevelInText(texts, level.nextLevel),
          })
        : texts.of(QuizTextKeys.devineFinVersNiveau, {
            'niveau': devineLevelInText(texts, devineLevels[played + 1]),
          });
    return Padding(
      key: const ValueKey('devine-level'),
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: QuizTextStyles.poppins(
                    size: 14,
                    weight: FontWeight.w700,
                    color: c.onFill,
                  ),
                ),
              ),
              if (next == played)
                Text(
                  '${math.min(score, goal)} / $goal',
                  style: QuizTextStyles.poppins(size: 14, color: c.onGreenSoft),
                ),
            ],
          ),
          if (next >= played) ...[
            const SizedBox(height: 8),
            QuizBar(
              value: next > played ? 1 : (score / goal).clamp(0.0, 1.0),
              height: 10,
              color: c.gold,
              track: c.onFill.withValues(alpha: 0.18),
            ),
          ],
          if (next == played) ...[
            const SizedBox(height: 6),
            Text(
              level.qualifyingStreak > 0
                  ? texts.of(QuizTextKeys.devineFinNiveauEncore, {
                      'seuil': goal,
                    })
                  : texts.of(QuizTextKeys.devineFinNiveauRegle, {
                      'seuil': goal,
                      'total': total,
                    }),
              style: QuizTextStyles.poppins(size: 12, color: c.onGreenSoft),
            ),
          ],
        ],
      ),
    );
  }
}

/// A missed surah, what it was taken for, and its excerpt again.
class _MissedCard extends StatelessWidget {
  const _MissedCard({
    super.key,
    required this.item,
    required this.chosen,
    required this.listening,
    required this.texts,
    required this.onReplay,
  });

  final QuizItem item;
  final int? chosen;
  final bool listening;
  final QuizTexts texts;
  final VoidCallback onReplay;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final surah = item.link.surah;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
      decoration: quizCardDecoration(c),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            quran.getSurahNameArabic(surah),
            textDirection: TextDirection.rtl,
            style: QuizTextStyles.arabic(size: 24, color: c.green),
          ),
          Text(
            quran.getSurahName(surah),
            style: QuizTextStyles.poppins(
              size: 15,
              weight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          if (chosen case final chosen?)
            Text(
              texts.of(QuizTextKeys.devineFinPrisePour, {
                'autre': quran.getSurahName(chosen),
              }),
              style: QuizTextStyles.poppins(size: 12.5, color: c.inkSecondary),
            ),
          const Spacer(),
          const SizedBox(height: 10),
          Material(
            color: c.greenLight,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: onReplay,
              child: Container(
                constraints: const BoxConstraints(minHeight: 44),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      listening
                          ? Icons.volume_up_rounded
                          : Icons.menu_book_rounded,
                      size: 18,
                      color: c.green,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        texts.of(
                          listening
                              ? QuizTextKeys.devineFinReecouter
                              : QuizTextKeys.devineFinRelire,
                        ),
                        style: QuizTextStyles.poppins(
                          size: 14,
                          weight: FontWeight.w700,
                          color: c.green,
                        ),
                      ),
                    ),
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
