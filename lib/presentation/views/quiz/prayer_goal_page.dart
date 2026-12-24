import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../core/reading/local_date.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/mastery_usecases.dart';
import '../../../domain/usecases/quiz/prayer_goal_usecases.dart';
import '../../cubits/seasonal_theme_cubit.dart';
import '../../widgets/quiz/mastery_widgets.dart';
import '../../widgets/quiz/medal_coin.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_effects.dart';
import '../../widgets/quiz/quiz_emblem.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_status_bar.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'mastery_page.dart';
import 'mastery_texts.dart';
import 'medal_pages.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

/// The icon of « Comprendre ma prière ».
const IconData prayerGoalIcon = Icons.mosque_rounded;

/// Days of Ramadan left for this user, today included, 0 during the Korité;
/// null out of the season.
int? ramadanDaysLeft(BuildContext context) {
  final season = context.watch<SeasonalThemeCubit?>();
  return season?.state.calendar?.daysLeftFrom(
    LocalDate.fromDateTime(season.now()),
  );
}

/// « 4 sourates acquises sur 11 ».
String prayerCountText(QuizTexts texts, PrayerGoal goal) => countedText(
  texts,
  goal.earned,
  one: QuizTextKeys.maPriereCompteUne,
  many: QuizTextKeys.maPriereCompte,
  also: {'n': goal.earned, 'total': goal.total},
);

/// « Comprendre ma prière »: the surahs recited the most in prayer, each
/// with its own path, and one button to go on.
class PrayerGoalPage extends StatelessWidget {
  static const String routeName = '/quiz-ma-priere';

  const PrayerGoalPage({super.key, this.services});

  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(PrayerGoal?, QuizTexts)>(
      // The day may change while a surah is open.
      reloadOnReturn: true,
      load: () async => (
        await services.mastery!.prayer(),
        await services.textsRepository.texts(),
      ),
      builder: (context, value, _) {
        final (goal, texts) = value;
        final c = QuizColors.of(context);
        // Closed remotely since it was opened.
        if (goal == null) {
          return Scaffold(
            backgroundColor: c.background,
            appBar: AppBar(backgroundColor: c.background),
          );
        }
        return Scaffold(
          backgroundColor: c.background,
          body: QuizStatusBar(
            color: c.greenHeader,
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      _Header(goal: goal, texts: texts),
                      _Message(goal: goal, texts: texts),
                      QuizColumn(
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                        child: Column(
                          spacing: 10,
                          children: [
                            for (final path in goal.paths)
                              _SurahTile(path: path, texts: texts),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: _Action(goal: goal, texts: texts),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.goal, required this.texts});

  final PrayerGoal goal;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.greenHeader, c.greenDark],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: QuizColumn(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: Icon(
                    Icons.chevron_left_rounded,
                    color: c.onFill,
                    size: 28,
                  ),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                texts.of(QuizTextKeys.maPriereTitre),
                                style: QuizTextStyles.poppins(
                                  size: 24,
                                  weight: FontWeight.w700,
                                  height: 1.25,
                                  color: c.onFill,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                texts.of(QuizTextKeys.maPriereSousTitre),
                                style: QuizTextStyles.poppins(
                                  size: 14,
                                  color: c.onGreenSoft,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        QuizEmblem(
                          icon: prayerGoalIcon,
                          size: 64,
                          background: c.onFill.withValues(alpha: 0.14),
                          foreground: c.gold,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    MasteryFillingBar(
                      learned: goal.learned / goal.verses,
                      confirmed: goal.confirmed / goal.verses,
                      track: c.onFill.withValues(alpha: 0.2),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      prayerCountText(texts, goal),
                      style: QuizTextStyles.poppins(
                        size: 14,
                        weight: FontWeight.w600,
                        color: c.onFill,
                      ),
                    ),
                    if (goal.started && !goal.isComplete)
                      Text(
                        learnedText(texts, goal.learned, goal.verses),
                        style: QuizTextStyles.poppins(
                          size: 13.5,
                          color: c.onGreenSoft,
                        ),
                      ),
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

/// What the goal is at the start, then the pace during Ramadan.
class _Message extends StatelessWidget {
  const _Message({required this.goal, required this.texts});

  final PrayerGoal goal;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final daysLeft = ramadanDaysLeft(context);
    final perDay = daysLeft == null ? null : goal.versesPerDay(daysLeft);
    final (IconData, String, String)? pace = daysLeft == null
        ? null
        : perDay == null
        ? (
            Icons.favorite_rounded,
            texts.of(QuizTextKeys.maPriereSansPresse),
            texts.of(QuizTextKeys.maPriereSansPresseTexte),
          )
        : (
            Icons.nightlight_round,
            countedText(
              texts,
              perDay,
              one: QuizTextKeys.maPriereRythmeUn,
              many: QuizTextKeys.maPriereRythme,
            ),
            texts.of(QuizTextKeys.maPriereRythmeTexte),
          );
    final notes = [
      if (goal.completedAt case final at?)
        (
          Icons.workspace_premium_rounded,
          texts.of(QuizTextKeys.maPriereFiniTitre),
          texts.of(QuizTextKeys.maPriereFiniTexte, {
            'date': medalDate(at, texts),
          }),
        )
      else if (goal.learned == goal.verses)
        (
          Icons.fact_check_outlined,
          texts.of(QuizTextKeys.maPrierePresque),
          texts.of(QuizTextKeys.maPrierePresqueTexte),
        )
      else ...[
        if (!goal.started)
          (
            Icons.lightbulb_outline_rounded,
            texts.of(QuizTextKeys.maPriereRegleTitre),
            texts.of(QuizTextKeys.maPriereRegle),
          ),
        ?pace,
      ],
    ];
    if (notes.isEmpty) return const SizedBox.shrink();
    return QuizColumn(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Column(
        spacing: 10,
        children: [
          for (final (icon, title, text) in notes)
            MasteryNote(icon: icon, title: title, text: text),
        ],
      ),
    );
  }
}

/// A surah of the goal: its coin, gold once won, and where the player is.
class _SurahTile extends StatelessWidget {
  const _SurahTile({required this.path, required this.texts});

  final MasteryOverview path;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final won = path.medalAt != null;
    final (String state, Color color) = won
        ? (texts.of(QuizTextKeys.maPriereEtatAcquise), c.onSuccess)
        : path.toConfirm > 0
        ? (texts.of(QuizTextKeys.maitriseEtatAConfirmer), c.onGold)
        : path.next == MasteryNextKind.comeBack
        ? (texts.of(QuizTextKeys.maPriereEtatDemain), c.onGold)
        : path.started
        ? (
            texts.of(QuizTextKeys.maitriseEtatEnCours, {
              'n': path.learned,
              'total': path.total,
            }),
            c.green,
          )
        : (texts.of(QuizTextKeys.maitriseEtatADecouvrir), c.inkSecondary);
    return QuizCard(
      key: ValueKey('prayer-${path.surah}'),
      padding: const EdgeInsets.all(12),
      onTap: () => Navigator.of(context).pushNamed(
        MasteryPage.routeName,
        arguments: SurahCardArguments(path.surah),
      ),
      child: Row(
        children: [
          // Changes when the player is back with the medal.
          QuizHop(
            value: won,
            child: MedalCoin(
              arabic: quran.getSurahNameArabic(path.surah),
              size: 48,
              muted: !won,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  path.name,
                  style: QuizTextStyles.poppins(
                    size: 15,
                    weight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                Text(
                  texts.of(QuizTextKeys.maPriereLigne, {
                    'n': path.surah,
                    'versets': path.verseCount,
                  }),
                  style: QuizTextStyles.poppins(
                    size: 13,
                    color: c.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 110),
            child: Text(
              state,
              textAlign: TextAlign.end,
              style: QuizTextStyles.poppins(
                size: 13,
                weight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The surah to go on with, or the sharing once they are all won.
class _Action extends StatelessWidget {
  const _Action({required this.goal, required this.texts});

  final PrayerGoal goal;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final next = goal.next;
    if (next == null && !goal.isComplete) return const SizedBox.shrink();
    return QuizColumn(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          if (next != null)
            QuizPrimaryButton(
              key: const ValueKey('prayer-next'),
              label: texts.of(
                next.started
                    ? QuizTextKeys.maPriereBoutonContinuer
                    : QuizTextKeys.maPriereBoutonCommencer,
                {'sourate': next.name},
              ),
              onPressed: () => Navigator.of(context).pushNamed(
                MasteryPage.routeName,
                arguments: SurahCardArguments(next.surah),
              ),
            ),
          if (goal.isComplete)
            QuizPrimaryButton(
              key: const ValueKey('prayer-share'),
              label: texts.of(QuizTextKeys.partagePartager),
              icon: Icons.ios_share_rounded,
              tone: QuizButtonTone.gold,
              onPressed: () => Navigator.of(context).pushNamed(
                MedalSharePage.routeName,
                arguments: const MedalArguments.prayer(),
              ),
            ),
        ],
      ),
    );
  }
}
