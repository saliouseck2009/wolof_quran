import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/domain/entities/audio_mode.dart';
import 'package:wolof_quran/core/analytics/analytics.dart';
import 'package:wolof_quran/core/analytics/analytics_navigator_observer.dart';
import 'package:wolof_quran/core/analytics/audio_analytics.dart';
import 'package:wolof_quran/core/analytics/download_analytics.dart';
import 'package:wolof_quran/core/analytics/reading_session_analytics.dart';
import 'package:wolof_quran/core/navigation/covered_page_route.dart';
import 'package:wolof_quran/core/navigation/surah_detail_arguments.dart';
import 'package:wolof_quran/core/services/audio_player_service.dart';
import 'package:wolof_quran/core/services/verse_completion.dart';
import 'package:wolof_quran/domain/entities/queued_audio_download_task.dart';

import '../../support/recording_analytics_service.dart';

void main() {
  late RecordingAnalyticsService sent;
  setUp(() => sent = RecordingAnalyticsService());

  PlayingAudioInfo audio(int surah, {int ayah = 0, bool playlist = true}) =>
      PlayingAudioInfo(
        surahNumber: surah,
        ayahNumber: ayah,
        reciterId: 'imamsarr',
        isPlaylist: playlist,
      );

  group('AudioAnalytics', () {
    test('counts the time listened, pauses left out', () {
      fakeAsync((time) {
        final tracker = AudioAnalytics(
          isRange: () => false,
          service: () => sent,
        );
        tracker.onAudio(audio(36));
        tracker.onState(AudioPlayerState.loading);
        expect(sent.events, isEmpty);
        tracker.onState(AudioPlayerState.playing);
        time.elapse(const Duration(seconds: 20));
        tracker.onAudio(audio(36, ayah: 1));
        tracker.onState(AudioPlayerState.paused);
        time.elapse(const Duration(minutes: 5));
        tracker.onState(AudioPlayerState.playing);
        time.elapse(const Duration(seconds: 10));
        tracker.onAudio(null);

        expect(sent.names, [
          'audio_start',
          'audio_progress',
          'audio_progress',
          'audio_session',
        ]);
        expect(sent.events.last.$2, {
          'surah': 36,
          'surah_code': 's_036',
          'reciter': 'imamsarr',
          'mode': 'arabic_wolof',
          'kind': 'surah',
          'seconds': 30,
        });
      });
    });

    test('a gapless move to the next surah is another listening', () {
      fakeAsync((time) {
        final tracker = AudioAnalytics(
          isRange: () => false,
          service: () => sent,
        );
        tracker.onAudio(audio(112));
        tracker.onState(AudioPlayerState.playing);
        time.elapse(const Duration(seconds: 15));
        tracker.onAudio(audio(113));
        expect(sent.names, [
          'audio_start',
          'audio_progress',
          'audio_session',
          'audio_start',
        ]);
        expect(sent.events.last.$2['surah'], 113);
      });
    });

    test('nothing is counted for an audio that never plays', () {
      final tracker = AudioAnalytics(isRange: () => false, service: () => sent);
      tracker.onAudio(audio(2));
      tracker.onState(AudioPlayerState.error);
      tracker.onAudio(null);
      expect(sent.events, isEmpty);
    });

    test('a listening closed by the system keeps its time', () {
      fakeAsync((time) {
        final tracker = AudioAnalytics(
          isRange: () => false,
          service: () => sent,
        );
        List<Object?> progress() => [
          for (final (name, parameters) in sent.events)
            if (name == 'audio_progress') parameters['seconds'],
        ];
        void verseEnds(int ayah) => tracker.onVerseCompleted(
          VerseCompletedEvent(
            surah: 2,
            ayah: ayah,
            reciterId: 'imamsarr',
            playbackRevision: 1,
          ),
        );
        tracker.onAudio(audio(2));
        tracker.onState(AudioPlayerState.playing);
        time.elapse(const Duration(minutes: 4));
        verseEnds(1);
        expect(progress(), isEmpty);
        time.elapse(const Duration(minutes: 2));
        verseEnds(2);
        expect(progress(), [360]);

        // A short while, then a pause: too little to be sent yet.
        time.elapse(const Duration(seconds: 5));
        tracker.onState(AudioPlayerState.paused);
        expect(progress(), [360]);
        // Waiting for the network is not a pause.
        tracker.onState(AudioPlayerState.playing);
        time.elapse(const Duration(seconds: 20));
        tracker.onState(AudioPlayerState.loading);
        expect(progress(), [360]);
        tracker.onState(AudioPlayerState.playing);
        time.elapse(const Duration(seconds: 15));
        tracker.onState(AudioPlayerState.paused);
        expect(progress(), [360, 40]);

        // The parts add up to the whole, each second once.
        tracker.onState(AudioPlayerState.playing);
        time.elapse(const Duration(seconds: 3));
        tracker.onAudio(null);
        expect(progress(), [360, 40, 3]);
        expect(sent.events.last.$1, 'audio_session');
        expect(sent.events.last.$2['seconds'], 403);
      });
    });

    test('a surah heard in full is told from one that was skipped', () {
      final tracker = AudioAnalytics(isRange: () => false, service: () => sent);
      void hear(List<int> ayahs, {int revision = 1}) {
        for (final ayah in ayahs) {
          tracker.onVerseCompleted(
            VerseCompletedEvent(
              surah: 112,
              ayah: ayah,
              reciterId: 'imamsarr',
              playbackRevision: revision,
            ),
          );
        }
      }

      tracker.onAudio(audio(112));
      // The introduction does not count, a verse heard twice counts once.
      hear([0, 1, 2, 2, 3, 4]);
      expect(sent.events.last.$2['verses'], 4);
      // Again, in repeat mode, then from the third verse of another playback.
      hear([1, 2, 3, 4]);
      expect(sent.events.last.$2['verses'], 4);
      hear([1, 2]);
      hear([3, 4], revision: 2);
      expect(sent.events.last.$2['verses'], 2);
      expect(sent.names, List.filled(3, 'audio_surah_complete'));
    });

    test('a surah is complete at its last verse only', () {
      final tracker = AudioAnalytics(isRange: () => false, service: () => sent);
      tracker.onAudio(audio(112));
      VerseCompletedEvent verse(int ayah, [String reciter = 'imamsarr']) =>
          VerseCompletedEvent(
            surah: 112,
            ayah: ayah,
            reciterId: reciter,
            playbackRevision: 1,
            mode: reciter == 'imamsarr'
                ? AudioMode.arabicAndWolof
                : AudioMode.arabicOnly,
          );
      tracker.onVerseCompleted(verse(3));
      expect(sent.events, isEmpty);
      tracker.onVerseCompleted(verse(4));
      expect(sent.names, ['audio_surah_complete']);

      // The Quran alone counts too.
      tracker.onVerseCompleted(verse(4, 'basfar'));
      expect(sent.names, ['audio_surah_complete', 'audio_surah_complete']);
      expect(sent.events.last.$2['mode'], 'arabic');
    });
  });

  group('DownloadAnalytics', () {
    QueuedAudioDownloadTask task(
      QueuedAudioDownloadStatus status, {
      double progress = 0,
      String? error,
    }) => QueuedAudioDownloadTask(
      reciterId: 'imamsarr',
      surahNumber: 2,
      status: status,
      progress: progress,
      attemptCount: 0,
      error: error,
      createdAt: DateTime(2026),
      updatedAt: DateTime(2026),
    );

    test('one start whatever the progress, then the result', () {
      final tracker = DownloadAnalytics(() => sent);
      tracker.onTasks([task(QueuedAudioDownloadStatus.queued)]);
      tracker.onTasks([task(QueuedAudioDownloadStatus.downloading)]);
      tracker.onTasks([
        task(QueuedAudioDownloadStatus.downloading, progress: 0.5),
      ]);
      tracker.onCompleted(task(QueuedAudioDownloadStatus.completed));
      expect(sent.names, ['audio_download_start', 'audio_download_success']);
      expect(sent.events.first.$2, {
        'surah': 2,
        'surah_code': 's_002',
        'reciter': 'imamsarr',
      });
      expect(sent.events.last.$2['update'], isFalse);
      tracker.onCompleted(
        task(QueuedAudioDownloadStatus.completed).copyWith(isUpdate: true),
      );
      expect(sent.events.last.$2['update'], isTrue);
    });

    test('a failure sends a code, never the message', () {
      final tracker = DownloadAnalytics(() => sent);
      tracker.onFailed(
        task(
          QueuedAudioDownloadStatus.failed,
          error: 'FileSystemException: /data/user/0/x (No space left)',
        ),
      );
      expect(sent.events.single.$2['reason'], 'storage_full');
      expect(downloadFailureReason('status code of 404 and'), 'http_404');
      expect(downloadFailureReason('receiveTimeout'), 'timeout');
      expect(downloadFailureReason('Failed host lookup'), 'network');
      expect(downloadFailureReason(null), 'other');
    });
  });

  test('ReadingSessionAnalytics leaves out hidden time and short visits', () {
    fakeAsync((time) {
      final session = ReadingSessionAnalytics(() => sent);
      time.elapse(const Duration(seconds: 3));
      session.end(withGoal: false);
      expect(sent.events, isEmpty);

      session.setVisible(true);
      time.elapse(const Duration(seconds: 40));
      session.onPageRead();
      session.setVisible(false);
      time.elapse(const Duration(minutes: 3));
      session.end(withGoal: true);
      expect(sent.events.single.$2, {
        'seconds': 40,
        'pages_read': 1,
        'with_goal': true,
      });
    });
  });

  testWidgets('one screen view per page, none for sheets', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [AnalyticsNavigatorObserver(() => sent)],
        onGenerateRoute: (settings) => MaterialPageRoute<void>(
          settings: settings,
          builder: (_) => const Scaffold(),
        ),
      ),
    );
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pushNamed(
      '/surah-detail',
      arguments: const SurahDetailArguments(surahNumber: 18),
    );
    await tester.pumpAndSettle();
    showModalBottomSheet<void>(
      context: tester.element(find.byType(Scaffold)),
      builder: (_) => const Text('sheet'),
    );
    await tester.pumpAndSettle();
    navigator.pop();
    await tester.pumpAndSettle();
    navigator.pop();
    await tester.pumpAndSettle();

    expect(sent.screens, ['home', 'surah-detail', 'home']);
    expect(sent.names, [AnalyticsEvents.surahOpen]);
    expect(sent.events.single.$2, {'surah': 18, 'surah_code': 's_018'});
  });

  testWidgets('a list opened under a surah is seen on the way back only', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        navigatorObservers: [AnalyticsNavigatorObserver(() => sent)],
        home: const Scaffold(),
      ),
    );
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator
      ..push(
        CoveredPageRoute<void>(
          settings: const RouteSettings(name: '/surahs'),
          builder: (_) => const Scaffold(),
        ),
      )
      ..push(
        MaterialPageRoute<void>(
          settings: const RouteSettings(name: '/surah-detail'),
          builder: (_) => const Scaffold(),
        ),
      );
    await tester.pumpAndSettle();
    expect(sent.screens, ['home', 'surah-detail']);
    navigator.pop();
    await tester.pumpAndSettle();
    expect(sent.screens, ['home', 'surah-detail', 'surahs']);
  });
}
