import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wolof_quran/presentation/cubits/audio_management_cubit.dart';
import 'package:wolof_quran/presentation/cubits/daily_inspiration_cubit.dart';
import 'package:wolof_quran/presentation/cubits/seasonal_theme_cubit.dart';
import '../../core/config/theme/seasonal_theme.dart';
import '../../core/layout/breakpoints.dart';
import '../../core/layout/content_constraint.dart';
import '../../l10n/generated/app_localizations.dart';
import '../cubits/quran_settings_cubit.dart';
import '../cubits/bookmark_cubit.dart';
import '../cubits/last_read_page_cubit.dart';
import '../cubits/quiz/daily_question_status_cubit.dart';
import '../../data/repositories/mushaf_repository.dart';
import '../../domain/repositories/bookmark_repository.dart';
import '../../service_locator.dart';
import '../../domain/repositories/reminder_repository.dart';
import '../../domain/repositories/quiz/quiz_rules_repository.dart';
import '../../domain/usecases/quiz/daily_question_usecases.dart';
import '../cubits/reminder_home_cubit.dart';
import '../widgets/reminder_home_entry.dart';
import '../widgets/home_header.dart';
import '../widgets/home_actions_grid.dart';
import '../widgets/quiz/home_daily_question_card.dart';
import '../widgets/quiz/home_prayer_goal_card.dart';
import '../widgets/reading_goals/home_reading_card.dart';
import '../widgets/seasonal/ramadan_banner.dart';
import '../utils/audio_error_formatter.dart';
import '../utils/quiz_entry_visibility.dart';
import 'quiz/quiz_loading.dart';
import '../widgets/snackbar.dart';

class HomePage extends StatelessWidget {
  static const String routeName = "/";

  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    // Read here, not in a provider's create: the reminder follows the app
    // language, and a new language makes a new cubit.
    final locale = Localizations.localeOf(context).languageCode;

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (context) =>
              BookmarkCubit(locator<BookmarkRepository>())..loadBookmarks(),
        ),
        BlocProvider(
          key: ValueKey('reminder-$locale'),
          create: (context) => ReminderHomeCubit(
            locator<ReminderRepository>(),
            locator<QuizRulesRepository>(),
          )..load(locale),
        ),
        BlocProvider(
          create: (_) => LastReadPageCubit(MushafRepository())..load(),
        ),
        BlocProvider(
          create: (_) => DailyQuestionStatusCubit(
            locator<LoadDailyQuestionStatusUseCase>(),
          )..load(),
        ),
        // Its settings are read when the card shows: the saved ones may come
        // after the home is built.
        BlocProvider(
          create: (context) =>
              DailyInspirationCubit(
                picker: context.read<SeasonalThemeCubit>().pickVerse,
              )..generateRandomAyah(
                context.read<QuranSettingsCubit>().state.selectedTranslation,
              ),
        ),
      ],
      child: MultiBlocListener(
        listeners: [
          // Not in the card, which is not always on screen.
          BlocListener<QuranSettingsCubit, QuranSettingsState>(
            listenWhen: (previous, current) =>
                previous.selectedTranslation != current.selectedTranslation,
            listener: (context, settings) => context
                .read<DailyInspirationCubit>()
                .updateTranslation(settings.selectedTranslation),
          ),
          BlocListener<AudioManagementCubit, AudioManagementState>(
            listenWhen: (previous, current) =>
                current is AudioManagementError &&
                previous is! AudioManagementError,
            listener: (context, audioState) {
              final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
              if (!isCurrentRoute) return;
              if (audioState is AudioManagementError) {
                final message = formatAudioError(
                  audioState.message,
                  AppLocalizations.of(context)!,
                );
                CustomSnackbar.showErrorSnackbar(context, message, duration: 3);
              }
            },
          ),
          BlocListener<AudioManagementCubit, AudioManagementState>(
            listenWhen: (_, current) =>
                current is AudioDownloadAlreadyInProgress,
            listener: (context, audioState) {
              final isCurrentRoute = ModalRoute.of(context)?.isCurrent ?? true;
              if (!isCurrentRoute) return;
              CustomSnackbar.showSnackbar(
                context,
                AppLocalizations.of(context)!.surahDownloadAlreadyInProgress,
                duration: 2,
              );
            },
          ),
        ],
        child: Scaffold(
          backgroundColor: colorScheme.surface,
          // The content scrolls up to the bottom edge of the screen.
          body: const SafeArea(
            bottom: false,
            child: _HomeReload(child: _HomeBody()),
          ),
        ),
      ),
    );
  }
}

/// Reads the reading position and the question of the day again when the
/// home is back on screen: both change in the pages opened from here, and
/// the question also changes with the day.
class _HomeReload extends StatefulWidget {
  final Widget child;

  const _HomeReload({required this.child});

  @override
  State<_HomeReload> createState() => _HomeReloadState();
}

class _HomeReloadState extends State<_HomeReload> with ReloadOnReturn {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: onReturn);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  void onReturn() {
    context.read<LastReadPageCubit>().load();
    context.read<DailyQuestionStatusCubit>().load();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The home content, laid out for the width of the window: the reading to
/// resume, the menu, then what is new today.
///
/// Compact and medium windows stack everything in one column; an
/// expanded one (a tablet in landscape) puts today's cards beside the
/// reading card and the menu, so the whole home fits without scrolling.
class _HomeBody extends StatelessWidget {
  const _HomeBody();

  static const double _margin = 24;

  /// Between the reading card, the menu and today's cards.
  static const double _gap = 22;

  @override
  Widget build(BuildContext context) {
    final sizeClass = WindowSizeClass.of(context);

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        _section(top: 16, child: const HomeHeader()),
        if (SeasonalTheme.of(context) == SeasonalTheme.ramadan)
          _section(top: 16, child: const RamadanBanner()),
        if (sizeClass == WindowSizeClass.expanded)
          _section(
            top: 16,
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      HomeReadingCard(),
                      SizedBox(height: _gap),
                      HomeActionsGrid(),
                    ],
                  ),
                ),
                SizedBox(width: 24),
                Expanded(child: _Today()),
              ],
            ),
          )
        else ...[
          _section(top: 16, child: const HomeReadingCard()),
          _section(top: _gap, child: const HomeActionsGrid()),
          _section(top: _gap, child: const _Today()),
        ],
        SliverPadding(
          padding: EdgeInsets.only(
            bottom: 40 + MediaQuery.paddingOf(context).bottom,
          ),
        ),
      ],
    );
  }

  Widget _section({required double top, required Widget child}) {
    return SliverContentConstraint(
      margin: _margin,
      sliver: SliverPadding(
        padding: EdgeInsets.only(top: top),
        sliver: SliverToBoxAdapter(child: child),
      ),
    );
  }
}

/// « Aujourd'hui »: the question of the day, then the reminder (or the verse of
/// the day). The question comes first: the verse can be long, and would push
/// it off the screen.
class _Today extends StatelessWidget {
  const _Today();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            AppLocalizations.of(context)!.today,
            style: TextStyle(
              fontFamily: 'Poppins',
              fontSize: 17,
              height: 1.35,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
        const SizedBox(height: 10),
        QuizEntryVisibilityBuilder(
          builder: (context, visible) => visible
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const HomeDailyQuestionCard(),
                    if (SeasonalTheme.of(context) == SeasonalTheme.ramadan)
                      const HomePrayerGoalCard(),
                  ],
                )
              : const SizedBox.shrink(),
        ),
        const ReminderOrDailyCard(),
      ],
    );
  }
}
