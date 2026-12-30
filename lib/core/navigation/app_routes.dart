import 'package:flutter/material.dart';

import 'package:wolof_quran/presentation/views/home_page.dart';
import 'package:wolof_quran/presentation/views/settings_page.dart';
import 'package:wolof_quran/presentation/views/surah_list_page.dart';
import 'package:wolof_quran/presentation/views/surah_detail_page.dart';
import 'package:wolof_quran/presentation/views/quran_settings_page.dart';
import 'package:wolof_quran/presentation/views/about_page.dart';
import 'package:wolof_quran/presentation/views/reciter_list_page.dart';
import 'package:wolof_quran/presentation/views/reciter_chapters_download_page.dart';
import 'package:wolof_quran/presentation/views/reciter_audio_updates_page.dart';
import 'package:wolof_quran/presentation/views/search_page.dart';
import 'package:wolof_quran/presentation/views/surah_audio_list_page.dart';
import 'package:wolof_quran/presentation/views/mushaf_page.dart';
import 'package:wolof_quran/presentation/views/privacy_policy_page.dart';
import 'package:wolof_quran/presentation/views/support_page.dart';
import 'package:wolof_quran/presentation/views/reading_goals_page.dart';
import 'package:wolof_quran/presentation/views/create_reading_goal_page.dart';
import 'package:wolof_quran/presentation/views/reading_goal_detail_page.dart';
import 'package:wolof_quran/presentation/views/reading_stats_page.dart';
import 'package:wolof_quran/presentation/views/quiz/daily_question_page.dart';
import 'package:wolof_quran/presentation/views/quiz/after_listening_pages.dart';
import 'package:wolof_quran/presentation/views/quiz/challenge_end_page.dart';
import 'package:wolof_quran/presentation/views/quiz/challenge_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/challenge_page.dart';
import 'package:wolof_quran/presentation/views/quiz/collection_page.dart';
import 'package:wolof_quran/presentation/views/quiz/duel_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/duel_page.dart';
import 'package:wolof_quran/presentation/views/quiz/collection_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_page.dart';
import 'package:wolof_quran/presentation/views/quiz/mastery_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/numbers_discover_page.dart';
import 'package:wolof_quran/presentation/views/quiz/numbers_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/devine_page.dart';
import 'package:wolof_quran/presentation/views/quiz/medal_pages.dart';
import 'package:wolof_quran/presentation/views/quiz/memorisation_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/memorisation_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_page.dart';
import 'package:wolof_quran/presentation/views/quiz/prayer_goal_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_calendar_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_achievements_page.dart';
import 'package:wolof_quran/presentation/views/quiz/performance_figures_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_entry_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_home_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_settings_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quiz_prototype_page.dart';
import 'package:wolof_quran/presentation/views/quiz/quick_round_page.dart';
import 'package:wolof_quran/presentation/views/quiz/recits_page.dart';
import 'package:wolof_quran/presentation/views/quiz/recit_page.dart';
import 'package:wolof_quran/presentation/views/quiz/manche_page.dart';
import 'package:wolof_quran/presentation/views/quiz/manche_bilan_page.dart';
import 'package:wolof_quran/presentation/views/quiz/revision_page.dart';
import 'package:wolof_quran/presentation/views/quiz/revision_game_page.dart';
import 'package:wolof_quran/presentation/views/quiz/revision_end_page.dart';
import 'package:wolof_quran/presentation/views/reminders/reminder_feed_page.dart';
import 'package:wolof_quran/presentation/views/reminders/reminder_favorites_page.dart';
import 'package:wolof_quran/domain/entities/reminders/reminder_card.dart';
import 'package:wolof_quran/core/navigation/quiz_arguments.dart';
import 'package:wolof_quran/core/navigation/quiz_page_route.dart';
import 'package:wolof_quran/presentation/widgets/audio/global_mini_player_shell.dart';
import 'package:wolof_quran/domain/entities/reciter.dart';
import 'package:wolof_quran/core/navigation/covered_page_route.dart';
import 'package:wolof_quran/core/navigation/surah_detail_arguments.dart';
import 'package:wolof_quran/core/navigation/surah_list_arguments.dart';
import 'package:wolof_quran/core/navigation/reciter_audio_updates_arguments.dart';
import 'package:wolof_quran/core/navigation/mushaf_arguments.dart';
import 'package:wolof_quran/core/navigation/create_reading_goal_arguments.dart';
import 'package:wolof_quran/core/navigation/reading_goal_detail_arguments.dart';

class AppRoutes {
  /// Root navigator, for navigation triggered outside the widget tree such
  /// as a tap on a reminder notification.
  static final navigatorKey = GlobalKey<NavigatorState>();

  static Route onGenerateRoutes(RouteSettings settings) {
    final args = settings.arguments;

    switch (settings.name) {
      case '/':
        return _materialRoute(view: HomePage(), settings: settings);
      case ReminderFeedPage.routeName:
        return _materialRoute(
          view: ReminderFeedPage(
            startCardId: args is ReminderCard ? args.id : null,
          ),
          settings: settings,
        );
      case ReminderFavoritesPage.routeName:
        return _materialRoute(
          view: const ReminderFavoritesPage(),
          settings: settings,
        );
      case '/settings':
        return _materialRoute(view: SettingsPage(), settings: settings);
      case '/surahs':
        return _materialRoute(
          view: SurahListPage(),
          settings: settings,
          covered: args is SurahListArguments && args.covered,
        );
      case '/surah-detail':
        int surahNumber;
        int? initialAyahNumber;

        if (args is SurahDetailArguments) {
          surahNumber = args.surahNumber;
          initialAyahNumber = args.initialAyahNumber;
        } else if (args is int) {
          surahNumber = args;
        } else if (args is Map && args['surahNumber'] is int) {
          surahNumber = args['surahNumber'] as int;
          if (args['initialAyahNumber'] is int) {
            initialAyahNumber = args['initialAyahNumber'] as int;
          }
        } else {
          return _errorRoute(settings);
        }
        return _materialRoute(
          view: SurahDetailPage(
            surahNumber: surahNumber,
            initialAyahNumber: initialAyahNumber,
            fromSurahList: args is SurahDetailArguments && args.fromSurahList,
            resumed: args is SurahDetailArguments && args.resumed,
          ),
          settings: settings,
          // The page has its own, with a button above it.
          withPlayer: false,
        );
      case '/quran-settings':
        return _materialRoute(view: QuranSettingsPage(), settings: settings);
      case AboutPage.routeName:
        return _materialRoute(view: AboutPage(), settings: settings);
      case SurahAudioListPage.routeName:
        return _materialRoute(view: SurahAudioListPage(), settings: settings);
      case MushafPage.routeName:
        return _materialRoute(
          view: MushafPage(
            initialPage: args is MushafArguments ? args.initialPage : null,
          ),
          settings: settings,
        );
      case ReadingGoalsPage.routeName:
        return _materialRoute(
          view: const ReadingGoalsPage(),
          settings: settings,
        );
      case ReadingGoalDetailPage.routeName:
        if (args is! ReadingGoalDetailArguments) {
          return _errorRoute(settings);
        }
        return _materialRoute(
          view: ReadingGoalDetailPage(goalId: args.goalId),
          settings: settings,
        );
      case ReadingStatsPage.routeName:
        return _materialRoute(
          view: const ReadingStatsPage(),
          settings: settings,
        );
      case CreateReadingGoalPage.routeName:
        return _materialRoute(
          view: CreateReadingGoalPage(
            arguments: args is CreateReadingGoalArguments
                ? args
                : const CreateReadingGoalArguments(),
          ),
          settings: settings,
        );
      case QuizEntryPage.routeName:
        return _materialRoute(
          view: QuizEntryPage(
            openAfter: args is QuizEntryArguments ? args.openAfter : null,
          ),
          settings: settings,
        );
      case MedalsPage.routeName:
        return _materialRoute(
          view: MedalsPage(
            surahsFirst: args is MedalsArguments && args.surahsFirst,
          ),
          settings: settings,
        );
      case MedalUnlockPage.routeName:
        if (args is! MedalArguments) return _errorRoute(settings);
        return _materialRoute(
          view: MedalUnlockPage(recitId: args.recitId),
          settings: settings,
        );
      case MedalPage.routeName:
        if (args is! MedalArguments) return _errorRoute(settings);
        return _materialRoute(
          view: MedalPage(recitId: args.recitId),
          settings: settings,
        );
      case MedalSharePage.routeName:
        if (args is! MedalArguments) return _errorRoute(settings);
        return _materialRoute(
          view: MedalSharePage(recitId: args.recitId),
          settings: settings,
        );
      case QuizSettingsPage.routeName:
        return _materialRoute(
          view: const QuizSettingsPage(),
          settings: settings,
        );
      case QuizHomePage.routeName:
        return _materialRoute(view: const QuizHomePage(), settings: settings);
      case DailyQuestionPage.routeName:
        return _materialRoute(
          view: const DailyQuestionPage(),
          settings: settings,
        );
      case RecitsPage.routeName:
        return _materialRoute(view: const RecitsPage(), settings: settings);
      case QuickRoundPage.routeName:
        return _materialRoute(
          view: QuickRoundPage(
            arguments: args is QuickRoundArguments
                ? args
                : const QuickRoundArguments(),
          ),
          settings: settings,
        );
      case DevinePage.routeName:
        return _materialRoute(view: const DevinePage(), settings: settings);
      case AfterListeningPage.routeName:
        if (args is! String) return _errorRoute(settings);
        return _materialRoute(
          view: AfterListeningPage(passageId: args),
          settings: settings,
        );
      case AfterListeningEndPage.routeName:
        if (args is! AfterListeningEndArguments) return _errorRoute(settings);
        return _materialRoute(
          view: AfterListeningEndPage(arguments: args),
          settings: settings,
        );
      case QuickRoundEndPage.routeName:
        if (args is! QuickRoundEndArguments) return _errorRoute(settings);
        return _materialRoute(
          view: QuickRoundEndPage(session: args.session),
          settings: settings,
        );
      case MasteryPage.routeName:
        if (args is! SurahCardArguments) return _errorRoute(settings);
        return _materialRoute(
          view: MasteryPage(surah: args.surah),
          settings: settings,
        );
      case PrayerGoalPage.routeName:
        return _materialRoute(view: const PrayerGoalPage(), settings: settings);
      case MasteryDiscoverPage.routeName:
        if (args is! MasteryStepArguments) return _errorRoute(settings);
        return _materialRoute(
          view: MasteryDiscoverPage(step: args.step, way: args.way),
          settings: settings,
        );
      case MasteryGamePage.routeName:
        if (args is! MasteryGameArguments) return _errorRoute(settings);
        return _materialRoute(
          view: MasteryGamePage(arguments: args),
          settings: settings,
        );
      case MasteryEndPage.routeName:
        if (args is! MasteryEndArguments) return _errorRoute(settings);
        return _materialRoute(
          view: MasteryEndPage(session: args.session),
          settings: settings,
        );
      case NumbersDiscoverPage.routeName:
        if (args is! NumberGroupArguments) return _errorRoute(settings);
        return _materialRoute(
          view: NumbersDiscoverPage(group: args.group),
          settings: settings,
        );
      case NumbersGamePage.routeName:
        if (args is! NumbersGameArguments) return _errorRoute(settings);
        return _materialRoute(
          view: NumbersGamePage(arguments: args),
          settings: settings,
        );
      case NumbersEndPage.routeName:
        if (args is! NumbersEndArguments) return _errorRoute(settings);
        return _materialRoute(
          view: NumbersEndPage(session: args.session),
          settings: settings,
        );
      case MemorisationPage.routeName:
        return _materialRoute(
          view: const MemorisationPage(),
          settings: settings,
        );
      case MemorisationGamePage.routeName:
        if (args is! MemorisationGameArguments) return _errorRoute(settings);
        return _materialRoute(
          view: MemorisationGamePage(arguments: args),
          settings: settings,
        );
      case MemorisationEndPage.routeName:
        if (args is! MemorisationEndArguments) return _errorRoute(settings);
        return _materialRoute(
          view: MemorisationEndPage(session: args.session),
          settings: settings,
        );
      case ChallengePage.routeName:
        return _materialRoute(view: const ChallengePage(), settings: settings);
      case ChallengeGamePage.routeName:
        if (args is! ChallengeGameArguments) return _errorRoute(settings);
        return _materialRoute(
          view: ChallengeGamePage(arguments: args),
          settings: settings,
        );
      case ChallengeEndPage.routeName:
        if (args is! ChallengeEndArguments) return _errorRoute(settings);
        return _materialRoute(
          view: ChallengeEndPage(session: args.session),
          settings: settings,
        );
      case DuelPage.routeName:
        return _materialRoute(view: const DuelPage(), settings: settings);
      case DuelGamePage.routeName:
        if (args is! DuelGameArguments) return _errorRoute(settings);
        return _materialRoute(
          view: DuelGamePage(arguments: args),
          settings: settings,
        );
      case PerformancePage.routeName:
        return _materialRoute(
          view: const PerformancePage(),
          settings: settings,
        );
      case PerformanceCalendarPage.routeName:
        return _materialRoute(
          view: const PerformanceCalendarPage(),
          settings: settings,
        );
      case PerformanceAchievementsPage.routeName:
        return _materialRoute(
          view: const PerformanceAchievementsPage(),
          settings: settings,
        );
      case PerformanceFiguresPage.routeName:
        return _materialRoute(
          view: const PerformanceFiguresPage(),
          settings: settings,
        );
      case CollectionPage.routeName:
        return _materialRoute(view: const CollectionPage(), settings: settings);
      case SurahCardPage.routeName:
        if (args is! SurahCardArguments) return _errorRoute(settings);
        return _materialRoute(
          view: SurahCardPage(surah: args.surah),
          settings: settings,
        );
      case CollectionGamePage.routeName:
        return _materialRoute(
          view: CollectionGamePage(
            surah: args is CollectionGameArguments ? args.surah : null,
          ),
          settings: settings,
        );
      case QuizPrototypePage.routeName:
        return _materialRoute(
          view: const QuizPrototypePage(),
          settings: settings,
        );
      case RecitPage.routeName:
        if (args is! RecitArguments) return _errorRoute(settings);
        return _materialRoute(
          view: RecitPage(recitId: args.recitId),
          settings: settings,
        );
      case MancheGamePage.routeName:
        if (args is! MancheArguments) return _errorRoute(settings);
        return _materialRoute(
          view: MancheGamePage(mancheId: args.mancheId),
          settings: settings,
        );
      case RevisionPage.routeName:
        return _materialRoute(view: const RevisionPage(), settings: settings);
      case RevisionGamePage.routeName:
        return _materialRoute(
          view: const RevisionGamePage(),
          settings: settings,
        );
      case RevisionEndPage.routeName:
        if (args is! RevisionEndArguments) return _errorRoute(settings);
        return _materialRoute(
          view: RevisionEndPage(session: args.session),
          settings: settings,
        );
      case MancheBilanPage.routeName:
        if (args is! MancheBilanArguments) return _errorRoute(settings);
        return _materialRoute(
          view: MancheBilanPage(session: args.session),
          settings: settings,
        );
      case SupportPage.routeName:
        return _materialRoute(view: const SupportPage(), settings: settings);
      case PrivacyPolicyPage.routeName:
        return _materialRoute(
          view: const PrivacyPolicyPage(),
          settings: settings,
        );
      case '/search':
        return _materialRoute(view: SearchPage(), settings: settings);
      case '/bookmarks':
        return _materialRoute(
          view: SearchPage(initialTab: 1),
          settings: settings,
        );
      case '/reciter-list':
        return _materialRoute(view: ReciterListPage(), settings: settings);
      case '/reciter-chapters':
        final reciter = args as Reciter;
        return _materialRoute(
          view: ReciterChaptersDownloadPage(reciter: reciter),
          settings: settings,
        );
      case ReciterAudioUpdatesPage.routeName:
        if (args is! ReciterAudioUpdatesArguments) {
          return _errorRoute(settings);
        }
        return _materialRoute(
          view: ReciterAudioUpdatesPage(
            reciter: args.reciter,
            initialNewSurahs: args.newSurahNumbers,
          ),
          settings: settings,
        );

      default:
        return _errorRoute(settings);
    }
  }

  static Route<dynamic> _materialRoute({
    required Widget view,
    required RouteSettings settings,
    bool covered = false,
    bool withPlayer = true,
  }) {
    if (settings.name?.startsWith('/quiz') ?? false) {
      return quizRoute(view: view, settings: settings);
    }
    Widget page(BuildContext _) =>
        withPlayer ? GlobalMiniPlayerShell(child: view) : view;
    return covered
        ? CoveredPageRoute(settings: settings, builder: page)
        : MaterialPageRoute(settings: settings, builder: page);
  }

  /// The pages that take the place of the game they end.
  static const Set<String> _quizResults = {
    AfterListeningEndPage.routeName,
    ChallengeEndPage.routeName,
    MancheBilanPage.routeName,
    MasteryEndPage.routeName,
    MedalUnlockPage.routeName,
    MemorisationEndPage.routeName,
    NumbersEndPage.routeName,
    QuickRoundEndPage.routeName,
    RevisionEndPage.routeName,
  };

  /// The quiz screens keep their bottom (answers, helps, « Continuer »):
  /// the tafsir mini-player is not drawn over them, the tafsir goes on.
  static Route<dynamic> quizRoute({
    required Widget view,
    required RouteSettings settings,
  }) => QuizPageRoute<dynamic>(
    settings: settings,
    fades: _quizResults.contains(settings.name),
    // Its texts are French or English, also when the app is in Arabic.
    builder: (_) =>
        Directionality(textDirection: TextDirection.ltr, child: view),
  );

  static Route<dynamic> _errorRoute(RouteSettings settings) {
    return MaterialPageRoute(
      settings: settings,
      builder: (_) {
        return Scaffold(
          appBar: AppBar(title: const Text("Error")),
          body: const Center(child: Text("Error page")),
        );
      },
    );
  }
}
