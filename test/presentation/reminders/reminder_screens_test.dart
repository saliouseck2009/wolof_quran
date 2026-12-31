import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/reminders/reminder_card.dart';
import 'package:wolof_quran/presentation/cubits/reminder_home_cubit.dart';
import 'package:wolof_quran/presentation/views/reminders/reminder_favorites_page.dart';
import 'package:wolof_quran/presentation/views/reminders/reminder_feed_page.dart';
import 'package:wolof_quran/presentation/views/reminders/reminder_invocations.dart';
import 'package:wolof_quran/presentation/views/reminders/reminder_share_page.dart';
import 'package:wolof_quran/presentation/views/reminders/reminder_widgets.dart';
import 'package:wolof_quran/presentation/widgets/reminder_home_entry.dart';

import '../../support/reminders/reminder_fakes.dart';

void main() {
  Future<void> narrow(WidgetTester tester, {double width = 320}) async {
    tester.view.physicalSize = Size(width, 690);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  group('feed (R3, R4)', () {
    testWidgets('starts on the daily reminder with its theme label, surah '
        'name and the next card announced', (tester) async {
      final repository = FakeReminderRepository(
        reminders: const [reminder945, reminder2152],
      );
      await tester.pumpWidget(
        reminderApp(
          ReminderFeedPage(
            services: fakeReminderServices(repository: repository),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('La facilité avec la difficulté'), findsOneWidget);
      expect(find.text('Espérance'), findsOneWidget);
      expect(find.text('esperance_et_reconfort'), findsNothing);
      expect(find.text('ASH SHARH 94:5-6'), findsOneWidget);
      expect(
        find.text('Glisse vers le haut · Gratitude · Al Baqarah 2:152'),
        findsOneWidget,
      );
    });

    testWidgets('a card is seen after two seconds only', (tester) async {
      final repository = FakeReminderRepository(reminders: const [reminder945]);
      await tester.pumpWidget(
        reminderApp(
          ReminderFeedPage(
            services: fakeReminderServices(repository: repository),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1500));
      expect(repository.viewed, isEmpty);
      await tester.pump(const Duration(milliseconds: 600));
      expect(repository.viewed, {'r-094-005': ReminderKind.reminder});
    });

    testWidgets('the Invocations tab follows its rule', (tester) async {
      for (final on in [false, true]) {
        await tester.pumpWidget(
          reminderApp(
            ReminderFeedPage(
              key: ValueKey(on),
              services: fakeReminderServices(
                repository: FakeReminderRepository(
                  reminders: const [reminder945],
                ),
                rules: FakeReminderRules(invocations: on),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Invocations'), on ? findsOneWidget : findsNothing);
      }
    });

    testWidgets('the heart starts from the saved state and keeps the kind', (
      tester,
    ) async {
      final repository = FakeReminderRepository(
        reminders: const [reminder945],
        kept: {'r-094-005'},
      );
      await tester.pumpWidget(
        reminderApp(
          ReminderFeedPage(
            services: fakeReminderServices(repository: repository),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Gardé'), findsOneWidget);
      await tester.tap(find.text('Gardé'));
      await tester.pumpAndSettle();
      expect(repository.kept, isEmpty);
      expect(find.text('Garder'), findsOneWidget);
    });

    testWidgets(
      'removed in « Mes rappels », the card says it on the way back',
      (tester) async {
        final repository = FakeReminderRepository(
          reminders: const [reminder945],
          kept: {'r-094-005'},
        );
        await tester.pumpWidget(
          reminderApp(
            ReminderFeedPage(
              services: fakeReminderServices(repository: repository),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Gardé'), findsOneWidget);
        await tester.tap(find.byTooltip('Mes rappels'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Retirer de Mes rappels'));
        await tester.pumpAndSettle();
        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();
        expect(find.text('Gardé'), findsNothing);
        expect(find.text('Garder'), findsOneWidget);
      },
    );

    testWidgets('a long text scrolls, then the same gesture changes card', (
      tester,
    ) async {
      await narrow(tester);
      final long = longestReminder();
      await tester.pumpWidget(
        reminderApp(
          ReminderFeedPage(
            services: fakeReminderServices(
              repository: FakeReminderRepository(
                reminders: [long, reminder2152],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> swipe(Finder text, double by) async {
        await tester.fling(text, Offset(0, by), 800);
        await tester.pumpAndSettle();
      }

      final text = find.byType(ReminderCardScroll);
      final start = tester.getTopLeft(find.text(long.title)).dy;
      await swipe(text, -200);
      // Still the long one, further down.
      expect(tester.getTopLeft(find.text(long.title)).dy, lessThan(start));

      var swipes = 0;
      while (find.text(reminder2152.title).evaluate().isEmpty) {
        expect(++swipes, lessThan(40));
        await swipe(text, -200);
      }
      expect(find.text(long.title), findsNothing);
      await swipe(text, 200);
      expect(find.text(long.title), findsOneWidget);
    });

    testWidgets('a short drag past the end of a long text comes back', (
      tester,
    ) async {
      await narrow(tester);
      final long = longestReminder();
      await tester.pumpWidget(
        reminderApp(
          ReminderFeedPage(
            services: fakeReminderServices(
              repository: FakeReminderRepository(
                reminders: [long, reminder2152],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final text = find.byType(ReminderCardScroll);
      final before = tester.getTopLeft(find.text(long.title));
      await tester.timedDrag(
        text,
        const Offset(0, 60),
        const Duration(seconds: 1),
      );
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text(long.title)), before);
    });

    testWidgets('a recitation that cannot be had says so; leaving the feed '
        'stops the sound', (tester) async {
      final audio = FakeReminderAudio(recitationOk: false);
      await tester.pumpWidget(
        reminderApp(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => ReminderFeedPage(
                    services: fakeReminderServices(
                      repository: FakeReminderRepository(
                        reminders: const [reminder945],
                      ),
                      audio: audio,
                    ),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Écouter'));
      await tester.pumpAndSettle();
      expect(audio.recitations, ['94:5-6']);
      expect(
        find.textContaining("La récitation n'est pas disponible"),
        findsOneWidget,
      );
      final before = audio.stops;
      await tester.tap(find.byTooltip('Fermer'));
      await tester.pumpAndSettle();
      expect(audio.stops, greaterThan(before));
    });

    testWidgets('tafsir of a surah not downloaded offers the download first', (
      tester,
    ) async {
      final offered = <int>[];
      await tester.pumpWidget(
        reminderApp(
          ReminderFeedPage(
            services: fakeReminderServices(
              repository: FakeReminderRepository(
                reminders: const [reminder945],
              ),
              audio: FakeReminderAudio(tafsirDownloaded: false),
              offerTafsirDownload: (_, surah, _) async {
                offered.add(surah);
                return false;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tafsir wolof'));
      await tester.pumpAndSettle();
      expect(offered, [94]);
      expect(find.text('Tafsir en wolof'), findsNothing);
    });

    testWidgets('tafsir sheet lists the verses with their duration', (
      tester,
    ) async {
      await tester.pumpWidget(
        reminderApp(
          ReminderFeedPage(
            services: fakeReminderServices(
              repository: FakeReminderRepository(
                reminders: const [reminder945],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Tafsir wolof'));
      await tester.pumpAndSettle();
      expect(find.text('Tafsir en wolof'), findsOneWidget);
      expect(find.text('Verset 5'), findsOneWidget);
      expect(find.text('Verset 6'), findsOneWidget);
      expect(find.text('1:04'), findsNWidgets(2));
      expect(find.text('Ouvrir dans le Coran'), findsOneWidget);
    });
  });

  group('invocations (R6)', () {
    testWidgets('list: filters by theme with their counts', (tester) async {
      await tester.pumpWidget(
        reminderApp(
          Scaffold(
            body: ReminderInvocationList(
              future: Future.value(const [invocation723, invocation2286]),
              services: fakeReminderServices(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Toutes · 2'), findsOneWidget);
      expect(find.text('Pardon et miséricorde'), findsNWidgets(2));
      expect(find.text('Reconnaître sa faute'), findsOneWidget);
      expect(find.text('Adam et son épouse'), findsOneWidget);
    });

    testWidgets('card: who, counter, other references, full verse of a '
        'partial invocation', (tester) async {
      final repository = FakeReminderRepository(
        invocations: const [invocation723, invocation2286],
      );
      await tester.pumpWidget(
        reminderApp(
          ReminderInvocationPage(
            cards: const [invocation723, invocation2286],
            initialIndex: 0,
            services: fakeReminderServices(repository: repository),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('1 / 2 · Pardon et miséricorde'), findsOneWidget);
      expect(find.text('Adam et son épouse'), findsOneWidget);
      expect(find.text('Aussi en 23:39'), findsOneWidget);
      await tester.tap(find.text('Voir le verset complet'));
      await tester.pumpAndSettle();
      expect(find.text('Verset complet · Al A\'raf 7:23'), findsOneWidget);
      expect(
        find.text('Tous deux dirent : « Ô notre Seigneur ! »'),
        findsOneWidget,
      );
    });

    testWidgets('a whole-verse invocation has no full verse button; keeping '
        'it stores an invocation', (tester) async {
      final repository = FakeReminderRepository(
        invocations: const [invocation2286],
      );
      await tester.pumpWidget(
        reminderApp(
          ReminderInvocationPage(
            cards: const [invocation2286],
            initialIndex: 0,
            services: fakeReminderServices(repository: repository),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Voir le verset complet'), findsNothing);
      await tester.tap(find.text('Garder'));
      await tester.pumpAndSettle();
      expect(repository.keptKinds, {'d-002-286': ReminderKind.invocation});
    });
  });

  group('my reminders (R5)', () {
    testWidgets('lists the kept cards with their count, removes one', (
      tester,
    ) async {
      final repository = FakeReminderRepository(
        reminders: const [reminder945, reminder2152],
        invocations: const [invocation723],
        kept: {'r-094-005', 'd-007-023'},
      );
      await tester.pumpWidget(
        reminderApp(
          ReminderFavoritesPage(
            services: fakeReminderServices(repository: repository),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Mes rappels'), findsOneWidget);
      expect(find.text('2 versets gardés'), findsOneWidget);
      expect(find.text('Reconnaître sa faute'), findsOneWidget);
      await tester.tap(find.byTooltip('Retirer de Mes rappels').first);
      await tester.pumpAndSettle();
      expect(find.text('1 verset gardé'), findsOneWidget);
    });

    testWidgets('a kept reminder opens the feed on it', (tester) async {
      final repository = FakeReminderRepository(
        reminders: const [reminder945, reminder2152],
        kept: {'r-002-152'},
      );
      await tester.pumpWidget(
        reminderApp(
          ReminderFavoritesPage(
            services: fakeReminderServices(repository: repository),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Souvenez-vous de Moi'));
      await tester.pumpAndSettle();
      expect(find.byType(ReminderFeedPage), findsOneWidget);
      expect(find.text('AL BAQARAH 2:152'), findsOneWidget);
    });

    testWidgets('empty state', (tester) async {
      await tester.pumpWidget(
        reminderApp(ReminderFavoritesPage(services: fakeReminderServices())),
      );
      await tester.pumpAndSettle();
      expect(find.text('Aucun verset gardé'), findsOneWidget);
      expect(find.textContaining('avec le cœur'), findsOneWidget);
    });
  });

  group('share image (R7)', () {
    testWidgets('is captured at 1080 × 1920', (tester) async {
      await tester.pumpWidget(
        reminderApp(const ReminderSharePage(card: reminder945)),
      );
      await tester.pumpAndSettle();
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find
            .ancestor(
              of: find.byType(ReminderShareImage),
              matching: find.byType(RepaintBoundary),
            )
            .first,
      );
      expect(boundary.size, ReminderShareImage.size);
      expect(1080 / boundary.size.width * boundary.size.height, 1920);
      expect(
        find.text('Partager l\'image', skipOffstage: false),
        findsOneWidget,
      );
      expect(find.text('Enregistrer dans la galerie'), findsNothing);
    });

    testWidgets('the longest passage fits the picture', (tester) async {
      await tester.pumpWidget(
        reminderApp(ReminderSharePage(card: longestReminder())),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });

  group('languages (R9)', () {
    const english = ReminderCard(
      id: 'r-094-005',
      kind: ReminderKind.reminder,
      surah: 94,
      startAyah: 5,
      endAyah: 6,
      theme: 'esperance_et_reconfort',
      title: 'Ease comes with hardship',
      arabic: 'فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا',
      translation: 'For indeed, with hardship will be ease.',
    );

    testWidgets('English entry when English is switched on', (tester) async {
      final cubit = ReminderHomeCubit(
        FakeReminderRepository(reminders: const [english]),
        FakeReminderRules(languages: const ['fr', 'en']),
      );
      await cubit.load('en');
      await tester.pumpWidget(
        reminderApp(
          BlocProvider.value(
            value: cubit,
            child: ReminderOrDailyCard(dailyCard: const Text('verse of day')),
          ),
          locale: 'en',
        ),
      );
      expect(find.text('Your daily reminder'), findsOneWidget);
      expect(find.text('Ease comes with hardship'), findsOneWidget);
      expect(find.text('verse of day'), findsNothing);
    });

    testWidgets('a language not switched on keeps the verse of the day', (
      tester,
    ) async {
      final cubit = ReminderHomeCubit(
        FakeReminderRepository(reminders: const [english]),
        FakeReminderRules(),
      );
      await cubit.load('ar');
      await tester.pumpWidget(
        reminderApp(
          BlocProvider.value(
            value: cubit,
            child: ReminderOrDailyCard(dailyCard: const Text('verse of day')),
          ),
          locale: 'ar',
        ),
      );
      expect(find.text('verse of day'), findsOneWidget);
      expect(find.byType(ReminderHomeEntry), findsNothing);
    });

    testWidgets('Arabic feed: right to left, Arabic surah name, no '
        'translation', (tester) async {
      const arabic = ReminderCard(
        id: 'r-094-005',
        kind: ReminderKind.reminder,
        surah: 94,
        startAyah: 5,
        endAyah: 6,
        theme: 'esperance_et_reconfort',
        title: 'مع العسر يسر',
        arabic: 'فَإِنَّ مَعَ ٱلْعُسْرِ يُسْرًا',
        translation: '',
      );
      await tester.pumpWidget(
        reminderApp(
          ReminderFeedPage(
            services: fakeReminderServices(
              repository: FakeReminderRepository(reminders: const [arabic]),
              rules: FakeReminderRules(languages: const ['fr', 'ar']),
            ),
          ),
          locale: 'ar',
        ),
      );
      await tester.pumpAndSettle();
      expect(
        Directionality.of(tester.element(find.text('مع العسر يسر'))),
        TextDirection.rtl,
      );
      expect(find.text('الرجاء والطمأنينة'), findsOneWidget);
      expect(find.textContaining('94:5-6'), findsWidgets);
    });
  });

  testWidgets('no screen asks the font for the sign it draws as a big dot', (
    tester,
  ) async {
    ReminderCard card(String id, ReminderKind kind) => ReminderCard(
      id: id,
      kind: kind,
      surah: 4,
      startAyah: 27,
      endAyah: 27,
      theme: 'esperance_et_reconfort',
      title: 'Titre',
      arabic: 'تَمِيلُوا\u06DF مَيْلًا',
      translation: 'Traduction',
    );
    final reminder = card('r-1', ReminderKind.reminder);
    final invocation = card('d-1', ReminderKind.invocation);
    final services = fakeReminderServices(
      repository: FakeReminderRepository(
        reminders: [reminder],
        invocations: [invocation],
        kept: {'r-1', 'd-1'},
      ),
    );
    final screens = <String, Widget>{
      'feed': ReminderFeedPage(services: services),
      'invocations': Scaffold(
        body: ReminderInvocationList(
          future: Future.value([invocation]),
          services: services,
        ),
      ),
      'invocation': ReminderInvocationPage(
        cards: [invocation],
        initialIndex: 0,
        services: services,
      ),
      'kept': ReminderFavoritesPage(services: services),
      'share': ReminderSharePage(card: reminder),
    };
    for (final MapEntry(key: name, value: screen) in screens.entries) {
      await tester.pumpWidget(
        reminderApp(KeyedSubtree(key: ValueKey(name), child: screen)),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('\u06DF', skipOffstage: false),
        findsNothing,
        reason: name,
      );
      expect(
        find.text('تَمِيلُوا\u0652 مَي\u06E1لًا', skipOffstage: false),
        findsWidgets,
        reason: name,
      );
    }
  });

  testWidgets('while loading, neither card flashes', (tester) async {
    final cubit = ReminderHomeCubit(
      FakeReminderRepository(reminders: const [reminder945]),
      FakeReminderRules(),
    );
    await tester.pumpWidget(
      reminderApp(
        BlocProvider.value(
          value: cubit,
          child: ReminderOrDailyCard(
            dailyCard: const Text('verse of day'),
            ramadan: false,
          ),
        ),
      ),
    );
    expect(find.text('verse of day'), findsNothing);
    expect(find.byType(ReminderHomeEntry), findsNothing);
  });

  testWidgets('Ramadan: verse of the day on top, entry right under it', (
    tester,
  ) async {
    final cubit = ReminderHomeCubit(
      FakeReminderRepository(reminders: const [reminder945]),
      FakeReminderRules(),
    );
    await cubit.load('fr');
    await tester.pumpWidget(
      reminderApp(
        BlocProvider.value(
          value: cubit,
          child: ReminderOrDailyCard(
            dailyCard: const Text('verse of day'),
            ramadan: true,
          ),
        ),
      ),
    );
    final verse = tester.getTopLeft(find.text('verse of day'));
    final entry = tester.getTopLeft(find.byType(ReminderHomeEntry));
    expect(verse.dy, lessThan(entry.dy));
  });

  group('small screens (R8): 320 wide, text ×2', () {
    for (final locale in ['fr', 'en', 'ar']) {
      testWidgets('feed with the longest passage ($locale)', (tester) async {
        await narrow(tester);
        await tester.pumpWidget(
          reminderApp(
            ReminderFeedPage(
              services: fakeReminderServices(
                repository: FakeReminderRepository(
                  reminders: [longestReminder(), reminder945],
                ),
              ),
            ),
            locale: locale,
            textScale: 2,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('invocation card and list ($locale)', (tester) async {
        await narrow(tester);
        await tester.pumpWidget(
          reminderApp(
            ReminderInvocationPage(
              cards: const [invocation723, invocation2286],
              initialIndex: 0,
              services: fakeReminderServices(),
            ),
            locale: locale,
            textScale: 2,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(
          reminderApp(
            Scaffold(
              body: ReminderInvocationList(
                future: Future.value(const [invocation723, invocation2286]),
                services: fakeReminderServices(),
              ),
            ),
            locale: locale,
            textScale: 2,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });

      testWidgets('my reminders, share and home entry ($locale)', (
        tester,
      ) async {
        await narrow(tester);
        final repository = FakeReminderRepository(
          reminders: [longestReminder()],
          invocations: const [invocation723],
          kept: {longestReminder().id, 'd-007-023'},
        );
        await tester.pumpWidget(
          reminderApp(
            ReminderFavoritesPage(
              services: fakeReminderServices(repository: repository),
            ),
            locale: locale,
            textScale: 2,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(
          reminderApp(
            ReminderSharePage(card: longestReminder()),
            locale: locale,
            textScale: 2,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final cubit = ReminderHomeCubit(
          FakeReminderRepository(reminders: [longestReminder()]),
          FakeReminderRules(languages: const ['fr', 'en', 'ar']),
        );
        await cubit.load(locale);
        await tester.pumpWidget(
          reminderApp(
            BlocProvider.value(
              value: cubit,
              child: ReminderOrDailyCard(
                dailyCard: const SizedBox(),
                ramadan: false,
              ),
            ),
            locale: locale,
            textScale: 2,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
