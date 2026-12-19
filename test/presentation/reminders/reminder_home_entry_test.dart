import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/quiz/quiz_rules.dart';
import 'package:wolof_quran/domain/entities/reminders/reminder_card.dart';
import 'package:wolof_quran/domain/repositories/quiz/quiz_rules_repository.dart';
import 'package:wolof_quran/domain/repositories/reminder_repository.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/cubits/reminder_home_cubit.dart';
import 'package:wolof_quran/presentation/widgets/reminder_home_entry.dart';

class _Rules implements QuizRulesRepository {
  final QuizRules value;
  _Rules(this.value);
  @override
  Future<QuizRules> rules() async => value;
}

class _Reminders implements ReminderRepository {
  final ReminderCard? value;
  _Reminders(this.value);
  @override
  Future<ReminderCard?> dailyReminder({
    required String localDate,
    required String locale,
  }) async => value;
  @override
  Future<List<ReminderCard>> feed({
    required String localDate,
    required String locale,
    required ReminderKind kind,
  }) async => value == null ? const [] : [value!];
  @override
  Future<List<ReminderCard>> favorites({required String locale}) async =>
      value == null ? const [] : [value!];
  @override
  Future<void> markViewed(
    String id,
    DateTime at, {
    ReminderKind kind = ReminderKind.reminder,
  }) async {}
  @override
  Future<bool> isKept(String id) async => false;
  @override
  Future<void> setKept(
    String id,
    DateTime? at, {
    ReminderKind kind = ReminderKind.reminder,
  }) async {}
}

QuizRules _enabledRules() => QuizRules(
  reviewStepsDays: [1],
  errorReturnStep: 1,
  hintKeepsStep: true,
  stars: const {},
  games: const {'rappels': QuizGameRule(active: true, wave: 1)},
  activeWaves: {1},
);

void main() {
  testWidgets('unavailable reminder shows no entry', (tester) async {
    final cubit = ReminderHomeCubit(_Reminders(null), _Rules(_enabledRules()));
    await cubit.load('fr');
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider.value(
          value: cubit,
          child: ReminderHomeEntry(onOpen: () {}),
        ),
      ),
    );
    expect(find.byType(ReminderHomeEntry), findsOneWidget);
    expect(find.text('Ton rappel du jour'), findsNothing);
  });

  test('disabled rule and disabled locale produce unavailable state', () async {
    final disabled = ReminderHomeCubit(
      _Reminders(
        const ReminderCard(
          id: 'r',
          kind: ReminderKind.reminder,
          surah: 1,
          startAyah: 1,
          endAyah: 1,
          theme: 't',
          title: 't',
          arabic: 'a',
          translation: 't',
        ),
      ),
      _Rules(QuizRules.defaults),
    );
    await disabled.load('fr');
    expect(disabled.state, isA<ReminderHomeUnavailable>());
    final locale = ReminderHomeCubit(
      _Reminders(null),
      _Rules(_enabledRules()),
      localeEnabled: (value) => value == 'fr',
    );
    await locale.load('en');
    expect(locale.state, isA<ReminderHomeUnavailable>());
  });

  testWidgets('entry shows title and fits a narrow enlarged screen', (
    tester,
  ) async {
    final card = const ReminderCard(
      id: 'r1',
      kind: ReminderKind.reminder,
      surah: 94,
      startAyah: 5,
      endAyah: 6,
      theme: 'Espérance',
      title: 'La difficulté vient avec la facilité',
      arabic: 'عسر',
      translation: 'Avec la difficulté vient la facilité.',
    );
    final cubit = ReminderHomeCubit(_Reminders(card), _Rules(_enabledRules()));
    await cubit.load('fr');
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(2)),
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SizedBox(
            width: 320,
            child: BlocProvider.value(
              value: cubit,
              child: ReminderHomeEntry(onOpen: () {}),
            ),
          ),
        ),
      ),
    );
    expect(find.text('Espérance'), findsOneWidget);
    expect(find.text('La difficulté vient avec la facilité'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('tapping the entry calls its open action', (tester) async {
    var opened = false;
    final cubit = ReminderHomeCubit(
      _Reminders(
        const ReminderCard(
          id: 'r',
          kind: ReminderKind.reminder,
          surah: 1,
          startAyah: 1,
          endAyah: 1,
          theme: 'Foi',
          title: 'Titre',
          arabic: 'آية',
          translation: 'Verse',
        ),
      ),
      _Rules(_enabledRules()),
    );
    await cubit.load('fr');
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: BlocProvider.value(
          value: cubit,
          child: ReminderHomeEntry(onOpen: () => opened = true),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    expect(opened, isTrue);
  });
}
