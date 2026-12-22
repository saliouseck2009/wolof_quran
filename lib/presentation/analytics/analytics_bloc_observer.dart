import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/analytics/analytics.dart';
import '../../domain/entities/quiz/session/quiz_session.dart';
import '../../domain/entities/reading_goal.dart';
import '../cubits/language_cubit.dart';
import '../cubits/quiz/quiz_game_cubit.dart';
import '../cubits/quran_settings_cubit.dart';
import '../cubits/reading_goals_cubit.dart';
import '../cubits/search_cubit.dart';
import '../cubits/theme_cubit.dart';

/// Turns the state changes of the app into events, so the cubits know
/// nothing about statistics. [next] keeps the debug logs.
class AnalyticsBlocObserver extends BlocObserver {
  final BlocObserver? next;
  final AnalyticsService Function() _service;

  /// Games already reported as finished, so that closing them is not
  /// counted as quitting.
  final Expando<bool> _finished = Expando();

  AnalyticsBlocObserver({this.next, AnalyticsService Function()? service})
    : _service = service ?? (() => analytics);

  void _log(String name, Map<String, Object?> parameters) =>
      _service().logEvent(name, parameters);

  @override
  void onCreate(BlocBase<dynamic> bloc) {
    super.onCreate(bloc);
    next?.onCreate(bloc);
    if (bloc is QuizGameCubit) {
      final session = bloc.state.session;
      if (_isOver(session)) {
        _finished[bloc] = true;
        return;
      }
      _log(AnalyticsEvents.quizStart, {
        'game': session.kind.storageName,
        'resumed': session.position > 0,
      });
    } else {
      _properties(bloc, bloc.state);
    }
  }

  @override
  void onChange(BlocBase<dynamic> bloc, Change<dynamic> change) {
    super.onChange(bloc, change);
    next?.onChange(bloc, change);
    final state = change.nextState;
    switch (bloc) {
      case QuizGameCubit():
        _onGame(bloc, (state as QuizGameState).session);
      case ReadingGoalsCubit():
        _onGoals(change.currentState as ReadingGoalsState, state);
      case SearchCubit():
        if (state is SearchLoaded) _onSearch(state);
      default:
        _properties(bloc, state);
    }
  }

  @override
  void onClose(BlocBase<dynamic> bloc) {
    super.onClose(bloc);
    next?.onClose(bloc);
    if (bloc is QuizGameCubit && _finished[bloc] != true) {
      final session = bloc.state.session;
      _log(AnalyticsEvents.quizQuit, {
        'game': session.kind.storageName,
        'answered': session.answers.length,
        'questions': session.items.length,
      });
    }
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    super.onError(bloc, error, stackTrace);
    next?.onError(bloc, error, stackTrace);
    _service().recordError(error, stackTrace);
  }

  @override
  void onEvent(Bloc<dynamic, dynamic> bloc, Object? event) {
    super.onEvent(bloc, event);
    next?.onEvent(bloc, event);
  }

  @override
  void onTransition(
    Bloc<dynamic, dynamic> bloc,
    Transition<dynamic, dynamic> transition,
  ) {
    super.onTransition(bloc, transition);
    next?.onTransition(bloc, transition);
  }

  void _properties(BlocBase<dynamic> bloc, Object? state) {
    final service = _service();
    switch (bloc) {
      case LanguageCubit():
        service.setUserProperty(
          AnalyticsUserProperties.appLanguage,
          (state as Locale).languageCode,
        );
      case ThemeCubit():
        service.setUserProperty(
          AnalyticsUserProperties.themeMode,
          (state as Enum).name,
        );
      case QuranSettingsCubit():
        final settings = state as QuranSettingsState;
        service
          ..setUserProperty(
            AnalyticsUserProperties.reciter,
            settings.selectedReciter?.id,
          )
          ..setUserProperty(
            AnalyticsUserProperties.translation,
            settings.selectedTranslation.name,
          );
    }
  }

  static bool _isOver(QuizSession session) =>
      session.isCompleted || session.current == null;

  void _onGame(QuizGameCubit game, QuizSession session) {
    if (_finished[game] == true || !_isOver(session)) return;
    _finished[game] = true;
    final milliseconds = session.answers.fold(
      0,
      (total, answer) => total + (answer.durationMs ?? 0),
    );
    _log(AnalyticsEvents.quizComplete, {
      'game': session.kind.storageName,
      'correct': session.correctAnswers,
      'answered': session.answers.length,
      'seconds': milliseconds ~/ 1000,
    });
  }

  void _onGoals(ReadingGoalsState before, ReadingGoalsState after) {
    // The first load only brings back what was saved.
    if (before.isLoading || identical(before.goals, after.goals)) return;
    final previous = {for (final p in before.goals) p.goal.id: p.goal};
    for (final progress in after.goals) {
      final goal = progress.goal;
      final old = previous[goal.id];
      if (old == null) {
        _log(AnalyticsEvents.goalCreate, {
          'days': goal.startDate.daysUntil(goal.endDate) + 1,
          'start_page': goal.startPage,
          'reminder': goal.reminder.enabled,
        });
        continue;
      }
      if (old.reminder.enabled != goal.reminder.enabled) {
        _log(AnalyticsEvents.goalReminder, {'enabled': goal.reminder.enabled});
      }
      if (old.status == goal.status) continue;
      final name = switch (goal.status) {
        ReadingGoalStatus.completed => AnalyticsEvents.goalComplete,
        ReadingGoalStatus.abandoned => AnalyticsEvents.goalAbandon,
        ReadingGoalStatus.paused => AnalyticsEvents.goalPause,
        ReadingGoalStatus.active => null,
      };
      if (name != null) {
        _log(name, {
          'pages_read': progress.validatedAt.length,
          'total_pages': goal.totalPages,
        });
      }
    }
  }

  /// The words themselves are never sent.
  void _onSearch(SearchLoaded state) => _log(AnalyticsEvents.search, {
    'found': state.results.isNotEmpty || state.reference != null,
    'results': state.results.length,
    'surah_shortcut': state.reference != null,
  });
}
