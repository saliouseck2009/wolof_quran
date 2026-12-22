import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/core/quiz/quiz_clock.dart';
import 'package:wolof_quran/core/reading/local_date.dart';
import 'package:wolof_quran/domain/usecases/quiz/quiz_game_usecases.dart';
import 'package:wolof_quran/presentation/analytics/analytics_bloc_observer.dart';
import 'package:wolof_quran/presentation/cubits/quiz/quiz_game_cubit.dart';
import 'package:wolof_quran/presentation/cubits/quran_settings_cubit.dart';
import 'package:wolof_quran/presentation/cubits/reading_goals_cubit.dart';
import 'package:wolof_quran/presentation/cubits/search_cubit.dart';
import 'package:wolof_quran/presentation/cubits/theme_cubit.dart';

import '../../support/fake_reading_goal_repository.dart';
import '../../support/quiz/fake_quiz_progress_repository.dart';
import '../../support/recording_analytics_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late RecordingAnalyticsService sent;
  late BlocObserver before;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    sent = RecordingAnalyticsService();
    before = Bloc.observer;
    Bloc.observer = AnalyticsBlocObserver(service: () => sent);
  });
  tearDown(() => Bloc.observer = before);

  QuizGameCubit game() {
    final session = fakeSession([fakeItem(1), fakeItem(2)]);
    final repository = FakeQuizProgressRepository(session);
    final clock = QuizClock();
    return QuizGameCubit(
      session,
      record: RecordAnswerUseCase(repository, clock),
      saveHelp: SaveHelpUseCase(repository),
      clock: clock,
    );
  }

  test('a finished game is complete once, and not quit when closed', () async {
    final cubit = game();
    await cubit.answer(1);
    cubit.next();
    await cubit.answer(0);
    cubit.next();
    await cubit.close();
    expect(sent.names, ['quiz_start', 'quiz_complete']);
    expect(sent.events.first.$2, {'game': 'manche', 'resumed': false});
    expect(sent.events.last.$2['correct'], 1);
    expect(sent.events.last.$2['answered'], 2);
  });

  test('a game closed before its end is quit', () async {
    final cubit = game();
    await cubit.answer(1);
    await cubit.close();
    expect(sent.names, ['quiz_start', 'quiz_quit']);
    expect(sent.events.last.$2, {
      'game': 'manche',
      'answered': 1,
      'questions': 2,
    });
  });

  test('goals: creation and abandon, never the name', () async {
    final repository = FakeReadingGoalRepository();
    final cubit = ReadingGoalsCubit(repository: repository, totalPages: 604);
    await cubit.load();
    final today = LocalDate.today();
    final goal = await cubit.createGoal(
      name: 'Khatm de Fatou',
      startPage: 1,
      startDate: today,
      endDate: today.addDays(29),
    );
    await cubit.abandonGoal(goal.id);
    await cubit.close();
    expect(sent.names, ['goal_create', 'goal_abandon']);
    expect(sent.events.first.$2['days'], 30);
    expect('${sent.events}', isNot(contains('Fatou')));

    // Loading the saved goals again creates nothing.
    sent.events.clear();
    final reopened = ReadingGoalsCubit(repository: repository, totalPages: 604);
    await reopened.load();
    await reopened.close();
    expect(sent.events, isEmpty);
  });

  test('a search never sends its words', () async {
    final cubit = SearchCubit()..searchWords('miséricorde');
    await cubit.stream.firstWhere((state) => state is SearchLoaded);
    await cubit.close();
    expect(sent.names, ['quran_search']);
    expect(sent.events.single.$2['found'], isTrue);
    expect('${sent.events}', isNot(contains('miséricorde')));
  });

  test('settings become user properties', () async {
    final theme = ThemeCubit();
    final settings = QuranSettingsCubit();
    expect(sent.properties['theme_mode'], 'system');
    expect(sent.properties['translation'], 'frHamidullah');
    await theme.close();
    await settings.close();
  });
}
