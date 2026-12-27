import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/services/audio_player_service.dart';
import 'package:wolof_quran/domain/entities/audio_mode.dart';
import 'package:wolof_quran/domain/entities/ayah_audio.dart';
import 'package:wolof_quran/domain/entities/reciter.dart';
import 'package:wolof_quran/domain/repositories/audio_repository.dart';
import 'package:wolof_quran/domain/repositories/download_repository.dart';
import 'package:wolof_quran/domain/usecases/download_surah_audio_usecase.dart';
import 'package:wolof_quran/domain/usecases/get_ayah_audios_usecase.dart';
import 'package:wolof_quran/domain/usecases/get_surah_audio_status_usecase.dart';
import 'package:wolof_quran/l10n/generated/app_localizations.dart';
import 'package:wolof_quran/presentation/cubits/audio_management_cubit.dart';
import 'package:wolof_quran/presentation/cubits/quran_settings_cubit.dart';
import 'package:wolof_quran/presentation/widgets/daily_inspiration_share_modal.dart';
import 'package:wolof_quran/service_locator.dart';

const _imamSarr = Reciter(
  id: imamSarrId,
  name: 'Imam Sarr',
  arabicName: 'إمام سار',
  modes: [AudioMode.arabicAndWolof, AudioMode.wolofOnly],
);

Reciter _basfar({bool allowVideoExport = true}) => Reciter(
  id: 'basfar',
  name: 'Abdullah Basfar',
  arabicName: 'عبد الله بصفر',
  modes: const [AudioMode.arabicAndWolof, AudioMode.arabicOnly],
  allowVideoExport: allowVideoExport,
);

const _seconds = {
  AudioMode.arabicAndWolof: 20,
  AudioMode.wolofOnly: 12,
  AudioMode.arabicOnly: 8,
};

class _Settings extends QuranSettingsCubit {
  _Settings(Reciter reciter, [AudioMode mode = AudioMode.arabicAndWolof]) {
    emit(
      state.copyWith(selectedReciter: reciter, audioModes: {reciter.id: mode}),
    );
  }
}

/// Every verse is on the phone, in a file of the folder its mode has.
class _Audio extends Fake implements AudioRepository {
  _Audio(this.root, this.settings, {this.keptWhole = const {}});

  final Directory root;
  final QuranSettingsCubit settings;

  /// Verses whose Arabic cannot be taken out.
  final Set<int> keptWhole;

  @override
  Future<List<AyahAudio>> getAyahAudios(
    String reciterId,
    int surah, {
    AudioMode? mode,
  }) async {
    final heard = mode ?? settings.state.audioModeOf(reciterId);
    return [
      for (var ayah = 1; ayah <= 7; ayah++)
        AyahAudio(
          surahNumber: surah,
          ayahNumber: ayah,
          reciterId: reciterId,
          localPath: _file(
            heard == AudioMode.wolofOnly && !keptWhole.contains(ayah)
                ? 'wolof_only'
                : 'whole',
            ayah,
          ),
          duration: Duration(seconds: _seconds[heard]!),
        ),
    ];
  }

  String _file(String folder, int ayah) {
    final file = File('${root.path}/$folder/001-00$ayah.mp3');
    if (!file.existsSync()) file.createSync(recursive: true);
    return file.path;
  }
}

class _Downloads extends Fake implements DownloadRepository {}

void main() {
  late Directory root;

  setUp(() => root = Directory.systemTemp.createTempSync('share_video_sound'));
  tearDown(() => root.deleteSync(recursive: true));

  Future<AudioManagementCubit> pumpSheet(
    WidgetTester tester,
    QuranSettingsCubit settings, {
    Set<int> keptWhole = const {},
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final repository = _Audio(root, settings, keptWhole: keptWhole);
    locator.registerSingleton<AudioRepository>(repository);
    addTearDown(() => locator.unregister<AudioRepository>());
    final audio = AudioManagementCubit(
      downloadSurahAudioUseCase: DownloadSurahAudioUseCase(repository),
      getSurahAudioStatusUseCase: GetSurahAudioStatusUseCase(repository),
      getAyahAudiosUseCase: GetAyahAudiosUseCase(repository),
      audioPlayerService: AudioPlayerService(),
      downloadRepository: _Downloads(),
    )..initialize();
    addTearDown(audio.close);
    addTearDown(settings.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<QuranSettingsCubit>.value(value: settings),
          BlocProvider<AudioManagementCubit>.value(value: audio),
        ],
        child: MaterialApp(
          locale: const Locale('fr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: const Scaffold(
            body: DailyInspirationShareModal(
              verseNumber: 2,
              arabicText: 'نص',
              translation: 'Louange à Allah',
              translationSource: 'Hamidullah',
              surahName: 'Al-Fatiha',
              surahNumber: 1,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return audio;
  }

  Finder sound(AudioMode mode) =>
      find.byKey(ValueKey('share-sound-${mode.name}'));

  bool isPicked(WidgetTester tester, AudioMode mode) => tester
      .widget<Semantics>(
        find.ancestor(of: sound(mode), matching: find.byType(Semantics)).first,
      )
      .properties
      .selected!;

  testWidgets('the video can be in Wolof only, without changing the setting', (
    tester,
  ) async {
    final settings = _Settings(_imamSarr);
    final audio = await pumpSheet(tester, settings);

    expect(find.text('Son de la vidéo'), findsOneWidget);
    expect(find.text('Arabe et wolof'), findsOneWidget);
    expect(isPicked(tester, AudioMode.arabicAndWolof), isTrue);
    expect(find.text('Vidéo · 0:20'), findsOneWidget);

    await tester.tap(sound(AudioMode.wolofOnly));
    await tester.pumpAndSettle();

    expect(isPicked(tester, AudioMode.wolofOnly), isTrue);
    expect(find.text('Vidéo · 0:12'), findsOneWidget);
    expect(find.byKey(const ValueKey('share-range-notice')), findsNothing);
    expect(settings.state.audioMode, AudioMode.arabicAndWolof);
    // The players do not receive the files of the video.
    expect(
      (audio.state as AudioManagementLoaded).getAyahAudios(imamSarrId, 1),
      isEmpty,
    );

    await tester.tap(sound(AudioMode.arabicAndWolof));
    await tester.pumpAndSettle();
    expect(find.text('Vidéo · 0:20'), findsOneWidget);
  });

  testWidgets('starts with what the person listens to', (tester) async {
    await pumpSheet(tester, _Settings(_imamSarr, AudioMode.wolofOnly));

    expect(isPicked(tester, AudioMode.wolofOnly), isTrue);
    expect(find.text('Vidéo · 0:12'), findsOneWidget);
  });

  testWidgets('tells when a verse keeps its Arabic', (tester) async {
    await pumpSheet(tester, _Settings(_imamSarr), keptWhole: {2});
    expect(find.byKey(const ValueKey('share-range-notice')), findsNothing);

    await tester.tap(sound(AudioMode.wolofOnly));
    await tester.pumpAndSettle();
    expect(find.textContaining("L'arabe n'a pas pu être retiré"), findsOne);
  });

  testWidgets('another reciter has his own two ways', (tester) async {
    await pumpSheet(tester, _Settings(_basfar()));
    expect(find.text('Coran et wolof'), findsOneWidget);

    await tester.tap(find.text('Coran seul'));
    await tester.pumpAndSettle();
    expect(find.text('Vidéo · 0:08'), findsOneWidget);
  });

  testWidgets('no sound to pick for a voice that may not be shared', (
    tester,
  ) async {
    await pumpSheet(tester, _Settings(_basfar(allowVideoExport: false)));
    expect(find.text('Son de la vidéo'), findsNothing);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await pumpSheet(
      tester,
      _Settings(_imamSarr),
      size: const Size(320, 568),
      textScale: 1.5,
    );
    expect(tester.takeException(), isNull);
    expect(sound(AudioMode.wolofOnly).hitTestable(), findsOneWidget);
  });
}
