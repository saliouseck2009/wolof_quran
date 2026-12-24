import 'package:clock/clock.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:wolof_quran/core/navigation/app_routes.dart';
import 'package:wolof_quran/domain/entities/backup/progress_backup.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/app_restart.dart';
import 'package:wolof_quran/presentation/widgets/backup/backup_reminder_button.dart';
import 'package:wolof_quran/presentation/widgets/backup/progress_backup_settings_item.dart';
import 'package:wolof_quran/presentation/widgets/backup/progress_backup_sheet.dart';
import 'package:wolof_quran/service_locator.dart';

import '../support/fake_progress_backup.dart';

/// Counts how many times the app was opened.
class _Home extends StatefulWidget {
  final void Function() onOpened;

  const _Home(this.onOpened);

  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  @override
  void initState() {
    super.initState();
    widget.onOpened();
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SingleChildScrollView(
      child: Column(
        children: [
          ProgressBackupSettingsItem(),
          BackupReminderButton(label: 'Rappel'),
        ],
      ),
    ),
  );
}

void main() {
  late FakeProgressBackups repository;
  late FakeBackupFiles files;
  late int opened;
  late List<String> steps;

  setUpAll(() async => initializeDateFormatting());

  setUp(() {
    repository = FakeProgressBackups();
    files = FakeBackupFiles();
    opened = 0;
    steps = [];
    locator.registerSingleton<ProgressBackupServices>(
      ProgressBackupServices(
        repository: repository,
        files: files,
        beforeRestore: () async => steps.add('before'),
        afterRestore: () async => steps.add('after'),
      ),
    );
    addTearDown(locator.reset);
  });

  Future<void> pump(WidgetTester tester, {String language = 'fr'}) async {
    await tester.pumpWidget(
      AppRestart(
        child: MaterialApp(
          navigatorKey: AppRoutes.navigatorKey,
          locale: Locale(language),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: _Home(() => opened++),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.text('Sauvegarde de ma progression'));
    await tester.pumpAndSettle();
  }

  Future<void> pickFile(WidgetTester tester) async {
    await openSheet(tester);
    await tester.tap(find.text('Restaurer un fichier'));
    await tester.pumpAndSettle();
  }

  testWidgets('saving shares the file and keeps its date', (tester) async {
    await pump(tester);
    expect(find.text('Aucun fichier'), findsOneWidget);
    await openSheet(tester);
    await tester.tap(find.text('Sauvegarder ma progression'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(repository.calls, ['create', 'saved']);
    expect(files.origin!.width, greaterThan(100));
    expect(find.text('Progression sauvegardée'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 3));

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text('Dernier fichier : 24 déc. 2026'), findsOneWidget);
  });

  testWidgets('leaving the share sheet saves nothing', (tester) async {
    files.shares = false;
    await pump(tester);
    await openSheet(tester);
    await tester.tap(find.text('Sauvegarder ma progression'));
    await tester.pumpAndSettle();
    expect(repository.calls, ['create']);
    expect(find.text('Progression sauvegardée'), findsNothing);
  });

  testWidgets('a file that cannot be created is told', (tester) async {
    repository.createError = StateError('full');
    await pump(tester);
    await openSheet(tester);
    await tester.tap(find.text('Sauvegarder ma progression'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text("Le fichier n'a pas pu être créé."), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    expect(repository.calls, isEmpty);
  });

  testWidgets('restoring shows both progresses, then opens the app again', (
    tester,
  ) async {
    await pump(tester);
    expect(opened, 1);
    await pickFile(tester);

    expect(find.text('Restaurer ce fichier ?'), findsOneWidget);
    expect(find.text('Ce fichier, créé le 20 déc. 2026 21:00'), findsOneWidget);
    expect(find.text('• 3 objectifs'), findsOneWidget);
    expect(find.text('• 12 signets'), findsOneWidget);
    expect(find.text('• 1204 réponses au quiz'), findsOneWidget);
    expect(
      find.text('Ce téléphone, utilisé le 24 déc. 2026 08:00'),
      findsOneWidget,
    );
    expect(find.text('• aucun signet'), findsOneWidget);
    expect(
      find.textContaining('Ce fichier est plus ancien que ce téléphone.'),
      findsOneWidget,
    );
    expect(repository.calls, ['open /picked/file']);
    expect(files.cleared, 1);

    await tester.tap(find.text('Remplacer'));
    await tester.pumpAndSettle();
    expect(repository.calls, ['open /picked/file', 'restore']);
    expect(opened, 2);
    expect(find.text('Progression restaurée'), findsOneWidget);
    expect(find.byType(BottomSheet), findsNothing);
    expect(steps, ['before']);

    await tester.tap(find.text('Fermer'));
    await tester.pumpAndSettle();
    expect(steps, ['before', 'after']);
  });

  testWidgets('nothing is replaced without the confirmation', (tester) async {
    await pump(tester);
    await pickFile(tester);
    await tester.tap(find.text('Annuler'));
    await tester.pumpAndSettle();
    expect(repository.calls, ['open /picked/file', 'discard']);
    expect(opened, 1);

    // Closing the dialog is not an agreement either.
    await tester.tap(find.text('Restaurer un fichier'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(repository.calls.last, 'discard');
    expect(repository.calls, isNot(contains('restore')));
  });

  testWidgets('a phone without progress has nothing to lose', (tester) async {
    repository.phone = const ProgressSummary(
      lastActivity: null,
      goals: 0,
      bookmarks: 0,
      answers: 0,
    );
    await pump(tester);
    await pickFile(tester);
    expect(
      find.text("Ce téléphone n'a pas encore de progression."),
      findsOneWidget,
    );
    expect(find.text('Remplacer'), findsNothing);
    await tester.tap(find.text('Restaurer'));
    await tester.pumpAndSettle();
    expect(repository.calls.last, 'restore');
  });

  testWidgets('a file that cannot be used is explained', (tester) async {
    await pump(tester);
    for (final (error, text) in [
      (BackupError.unreadable, 'ou il est abîmé'),
      (BackupError.newer, "Mettez l'application à jour"),
    ]) {
      repository.openError = BackupException(error);
      await pickFile(tester);
      expect(find.textContaining(text), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      await tester.pumpAndSettle(const Duration(seconds: 7));
      await tester.tapAt(const Offset(20, 20));
      await tester.pumpAndSettle();
    }
    expect(opened, 1);
    expect(files.cleared, 2);
  });

  testWidgets('choosing no file changes nothing', (tester) async {
    files.picked = null;
    await pump(tester);
    await pickFile(tester);
    expect(repository.calls, isEmpty);
    expect(find.byType(AlertDialog), findsNothing);
  });

  testWidgets('a restoration that fails opens the app as it was', (
    tester,
  ) async {
    repository.restoreError = StateError('disk');
    await pump(tester);
    await pickFile(tester);
    await tester.tap(find.text('Remplacer'));
    await tester.pumpAndSettle();
    expect(opened, 2);
    expect(find.text('Restauration impossible'), findsOneWidget);
    await tester.tap(find.text('Fermer'));
    await tester.pumpAndSettle();
    expect(repository.calls.last, 'discard');
    expect(steps, ['before']);
  });

  testWidgets('the reminder leaves people who saved lately alone', (
    tester,
  ) async {
    await withClock(Clock.fixed(DateTime(2026, 12, 24)), () async {
      for (final (days, shown) in [(null, true), (3, false), (31, true)]) {
        repository.lastSavedAt = days == null
            ? null
            : DateTime(2026, 12, 24).subtract(Duration(days: days));
        await tester.pumpWidget(const SizedBox());
        await pump(tester);
        expect(find.text('Rappel'), shown ? findsOneWidget : findsNothing);
      }
      await tester.tap(find.text('Rappel'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
    });
  });

  for (final language in ['fr', 'en', 'ar']) {
    testWidgets('320 wide, text ×2, $language: nothing overflows', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 568);
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await pump(tester, language: language);
      await tester.tap(find.byIcon(Icons.save_alt_rounded).first);
      await tester.pumpAndSettle();
      final restore = find.byIcon(Icons.settings_backup_restore_rounded);
      await tester.ensureVisible(restore);
      await tester.pumpAndSettle();
      await tester.tap(restore);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
