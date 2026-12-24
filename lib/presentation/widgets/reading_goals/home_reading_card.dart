import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/config/theme/seasonal_theme.dart';
import '../../../core/config/theme/theme.dart';
import '../../../core/mushaf/quran_page_data.dart';
import '../../../core/navigation/create_reading_goal_arguments.dart';
import '../../../domain/entities/reading_goal_progress.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/last_read_page_cubit.dart';
import '../../cubits/reading_goals_cubit.dart';
import '../../utils/home_card_colors.dart';
import '../../views/create_reading_goal_page.dart';
import '../../views/mushaf_page.dart';
import '../seasonal/moon_phase_progress.dart';
import 'reading_goal_actions.dart';

/// "Continue reading", the main card of the home: the surah and the page
/// where the reading stopped, and a button that reopens the mushaf there.
///
/// It follows the goal of the mushaf (or the first ongoing one) and shows
/// its progress. Without a goal it resumes the last page seen, and offers
/// to create a goal.
class HomeReadingCard extends StatelessWidget {
  const HomeReadingCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ReadingGoalsCubit, ReadingGoalsState>(
      builder: (context, state) {
        if (state.isLoading) {
          return const _HeroPlaceholder();
        }
        final progress =
            state.activeProgress ??
            (state.ongoing.isNotEmpty ? state.ongoing.first : null);
        if (progress != null) {
          return _GoalCard(progress: progress);
        }
        return BlocBuilder<LastReadPageCubit, int?>(
          builder: (context, page) => page == null
              ? const _HeroPlaceholder()
              : _FreeReadingCard(page: page),
        );
      },
    );
  }
}

class _GoalCard extends StatelessWidget {
  final ReadingGoalProgress progress;

  const _GoalCard({required this.progress});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final fraction = progress.metrics.fraction;
    final percent = localizations.percentValue(progress.metrics.percent);
    final started = progress.validatedAt.isNotEmpty;

    void resume() => ReadingGoalActions.continueReading(context, progress);

    return _HeroShell(
      onTap: () => ReadingGoalActions.openDetail(context, progress.goal.id),
      children: [
        _ReadingPosition(
          page: progress.resumePage,
          readingName: progress.goal.name,
          started: started,
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final indicator = SeasonalTheme.of(context) == SeasonalTheme.ramadan
                ? _MoonProgress(fraction: fraction, label: percent)
                : _ProgressBar(fraction: fraction, label: percent);
            final button = _ResumeButton(started: started, onPressed: resume);
            if (constraints.maxWidth < _scaled(context, 210)) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [indicator, const SizedBox(height: 14), button],
              );
            }
            return Row(
              children: [
                Expanded(child: indicator),
                const SizedBox(width: 16),
                button,
              ],
            );
          },
        ),
      ],
    );
  }
}

class _FreeReadingCard extends StatelessWidget {
  final int page;

  const _FreeReadingCard({required this.page});

  @override
  Widget build(BuildContext context) {
    // The mushaf opens on page 1 until it is read.
    final started = page > 1;

    void resume() => Navigator.pushNamed(context, MushafPage.routeName);

    return _HeroShell(
      onTap: resume,
      children: [
        _ReadingPosition(
          page: page,
          readingName: AppLocalizations.of(context)!.freeReading,
          started: started,
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            const create = _CreateGoalButton();
            final button = _ResumeButton(started: started, onPressed: resume);
            if (constraints.maxWidth < _scaled(context, 270)) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [button, const SizedBox(height: 10), create],
              );
            }
            return Row(
              children: [
                const Expanded(child: create),
                const SizedBox(width: 10),
                button,
              ],
            );
          },
        ),
      ],
    );
  }
}

/// [size] grown with the text size of the user, to choose a layout.
double _scaled(BuildContext context, double size) =>
    MediaQuery.textScalerOf(context).scale(14) / 14 * size;

class _HeroShell extends StatelessWidget {
  final VoidCallback? onTap;
  final List<Widget> children;

  const _HeroShell({required this.children, this.onTap});

  static const double _gap = 14;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: homeHeroColor(Theme.of(context).colorScheme),
      borderRadius: BorderRadius.circular(24),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, child) in children.indexed) ...[
                if (index > 0) const SizedBox(height: _gap),
                child,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Keeps the room of the card while the reading position loads, so the menu
/// under it does not jump.
class _HeroPlaceholder extends StatelessWidget {
  const _HeroPlaceholder();

  @override
  Widget build(BuildContext context) =>
      _HeroShell(children: [SizedBox(height: _scaled(context, 64) + 58)]);
}

/// Where the reading stands: the surah and the page, with the Arabic name of
/// the surah in gold beside them.
class _ReadingPosition extends StatelessWidget {
  final int page;

  /// What is being read: the name of the goal, or free reading.
  final String readingName;

  /// False before the first page: the card then invites to start.
  final bool started;

  const _ReadingPosition({
    required this.page,
    required this.readingName,
    required this.started,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final muted = homeHeroMutedInk(colorScheme);
    final surah = getPageInfo(page).primarySurahNumber;
    final pageLabel = localizations.pageNumberLabel(page);
    // In Arabic the name in gold already says the surah.
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                started
                    ? localizations.continueReading
                    : localizations.startReading,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 12.5,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                  color: muted,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                isArabic ? pageLabel : quran.getSurahName(surah),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 22,
                  height: 1.3,
                  fontWeight: FontWeight.w700,
                  letterSpacing: isArabic ? 0 : -0.3,
                  color: colorScheme.onPrimary,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                isArabic ? readingName : '$pageLabel · $readingName',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  height: 1.35,
                  color: muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        // Long names shrink instead of pushing the texts away.
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 130),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              quran.getSurahNameArabic(surah),
              textDirection: TextDirection.rtl,
              textScaler: TextScaler.noScaling,
              locale: const Locale('ar'),
              style: const TextStyle(
                fontFamily: 'Hafs',
                fontSize: 44,
                height: 1.25,
                color: homeHeroGold,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double fraction;
  final String label;

  const _ProgressBar({required this.fraction, required this.label});

  @override
  Widget build(BuildContext context) {
    // Announced as a label: a progress value must be a plain number, which
    // the Arabic percent is not.
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: LinearProgressIndicator(
        value: fraction.clamp(0.0, 1.0),
        minHeight: 6,
        borderRadius: BorderRadius.circular(6),
        color: homeHeroGold,
        backgroundColor: Theme.of(
          context,
        ).colorScheme.onPrimary.withValues(alpha: 0.2),
      ),
    );
  }
}

/// During Ramadan the reading fills a moon instead of a bar.
class _MoonProgress extends StatelessWidget {
  final double fraction;
  final String label;

  const _MoonProgress({required this.fraction, required this.label});

  /// The card is a night sky in light mode too: the moon takes its night
  /// colors.
  static final ThemeData _night = const MaterialTheme(
    season: SeasonalTheme.ramadan,
  ).dark();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Theme(
        data: _night,
        child: MoonPhaseProgress(fraction: fraction, label: label, size: 44),
      ),
    );
  }
}

const _buttonShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.all(Radius.circular(14)),
);

const _buttonTextStyle = TextStyle(
  fontFamily: 'Poppins',
  fontSize: 14,
  height: 1.35,
  fontWeight: FontWeight.w600,
);

class _ResumeButton extends StatelessWidget {
  final bool started;
  final VoidCallback onPressed;

  const _ResumeButton({required this.started, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: colorScheme.onPrimary,
        foregroundColor: Color.lerp(colorScheme.primary, Colors.black, 0.2),
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 15),
        shape: _buttonShape,
        textStyle: _buttonTextStyle,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: onPressed,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              started
                  ? localizations.resumeReading
                  : localizations.startReadingAction,
            ),
            const SizedBox(width: 6),
            const Icon(Icons.arrow_forward_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}

class _CreateGoalButton extends StatelessWidget {
  const _CreateGoalButton();

  @override
  Widget build(BuildContext context) {
    final onPrimary = Theme.of(context).colorScheme.onPrimary;
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: onPrimary.withValues(alpha: 0.14),
        foregroundColor: onPrimary,
        minimumSize: const Size(0, 44),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        shape: _buttonShape,
        textStyle: _buttonTextStyle,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      onPressed: () => Navigator.pushNamed(
        context,
        CreateReadingGoalPage.routeName,
        arguments: const CreateReadingGoalArguments(),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(AppLocalizations.of(context)!.createReadingGoal),
      ),
    );
  }
}
