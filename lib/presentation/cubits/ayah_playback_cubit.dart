import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import '../../core/services/audio_player_service.dart';
import '../../core/services/listening_service.dart';
import '../../domain/entities/arriving_audio.dart';
import '../../domain/entities/audio_mode.dart';
import 'audio_management_cubit.dart';

// States
abstract class AyahPlaybackState extends Equatable {
  const AyahPlaybackState();

  @override
  List<Object?> get props => [];
}

class AyahPlaybackInitial extends AyahPlaybackState {}

class AyahPlaybackLoading extends AyahPlaybackState {
  final int surahNumber;
  final int ayahNumber;
  final String reciterId;

  const AyahPlaybackLoading({
    required this.surahNumber,
    required this.ayahNumber,
    required this.reciterId,
  });

  @override
  List<Object?> get props => [surahNumber, ayahNumber, reciterId];
}

class AyahPlaybackError extends AyahPlaybackState {
  final String message;
  final int surahNumber;
  final int ayahNumber;

  /// Why the verse did not come, when it was not on the phone.
  final FetchBlock? block;

  const AyahPlaybackError({
    required this.message,
    required this.surahNumber,
    required this.ayahNumber,
    this.block,
  });

  @override
  List<Object?> get props => [message, surahNumber, ayahNumber, block];
}

// Cubit
class AyahPlaybackCubit extends Cubit<AyahPlaybackState> {
  final AudioPlayerService _audioPlayerService;
  final AudioManagementCubit _audioManagementCubit;

  /// Plays a verse that is not on the phone yet.
  final ListeningService? _listening;
  int _requests = 0;
  Completer<void>? _cancelled;

  AyahPlaybackCubit({
    required AudioPlayerService audioPlayerService,
    required AudioManagementCubit audioManagementCubit,
    ListeningService? listening,
  }) : _listening = listening,
       _audioPlayerService = audioPlayerService,
       _audioManagementCubit = audioManagementCubit,
       super(AyahPlaybackInitial());

  /// Whether a verse is heard without downloading its surah first.
  bool get fetchesVerses => _listening?.isOn ?? false;

  /// Play or pause a specific ayah, in [mode] for this time or as set. With
  /// [ask], a verse that is not there may come through mobile data.
  Future<void> toggleAyahPlayback({
    required int surahNumber,
    required int ayahNumber,
    required String reciterId,
    String? surahName,
    AudioMode? mode,
    AskMobileData? ask,
  }) async {
    final waiting = state;
    if (fetchesVerses &&
        waiting is AyahPlaybackLoading &&
        waiting.surahNumber == surahNumber &&
        waiting.ayahNumber == ayahNumber &&
        waiting.reciterId == reciterId) {
      // Touched again while it is coming: no longer wanted.
      _requests++;
      _cancelled?.complete();
      _cancelled = null;
      emit(AyahPlaybackInitial());
      return;
    }
    try {
      // Check if this ayah is currently playing
      final currentAudio = _audioPlayerService.currentPlayingAudio;
      final playerState = _audioPlayerService.currentPlayerState;

      final isThisAyahPlaying =
          currentAudio != null &&
          currentAudio.surahNumber == surahNumber &&
          currentAudio.verseNumber == ayahNumber &&
          currentAudio.reciterId == reciterId;

      if (isThisAyahPlaying) {
        // If this ayah is currently playing, pause/resume
        if (playerState == AudioPlayerState.playing) {
          await _audioPlayerService.pause();
        } else if (playerState == AudioPlayerState.paused) {
          await _audioPlayerService.resume();
        }
      } else {
        // Need to play this ayah
        await _playAyah(
          surahNumber: surahNumber,
          ayahNumber: ayahNumber,
          reciterId: reciterId,
          surahName: surahName,
          mode: mode,
          ask: ask,
        );
      }
    } catch (e) {
      emit(
        AyahPlaybackError(
          message: e.toString(),
          surahNumber: surahNumber,
          ayahNumber: ayahNumber,
        ),
      );
    }
  }

  Future<void> _playAyah({
    required int surahNumber,
    required int ayahNumber,
    required String reciterId,
    String? surahName,
    AudioMode? mode,
    AskMobileData? ask,
  }) async {
    final request = ++_requests;
    emit(
      AyahPlaybackLoading(
        surahNumber: surahNumber,
        ayahNumber: ayahNumber,
        reciterId: reciterId,
      ),
    );

    final listening = _listening;
    if (listening != null && listening.isOn) {
      _cancelled?.complete();
      final cancelled = _cancelled = Completer<void>();
      try {
        final files = await listening.versesOf(
          reciterId,
          {
            surahNumber: {ayahNumber},
          },
          mode: mode,
          ask: ask,
          cancelled: cancelled.future,
        );
        // Another verse was asked for meanwhile, or this one was refused.
        if (request != _requests || isClosed) return;
        emit(AyahPlaybackInitial());
        if (files == null) return;
        await _audioPlayerService.playAyah(
          filePath: files.single.localPath,
          surahNumber: surahNumber,
          ayahNumber: ayahNumber,
          reciterId: reciterId,
          surahName: surahName,
        );
      } catch (e) {
        if (request != _requests || isClosed) return;
        emit(
          AyahPlaybackError(
            message: e.toString(),
            surahNumber: surahNumber,
            ayahNumber: ayahNumber,
            block: e is FetchException ? e.block : null,
          ),
        );
      } finally {
        if (identical(_cancelled, cancelled)) _cancelled = null;
      }
      return;
    }

    try {
      // Ensure AudioManagementCubit is in loaded state first
      final currentState = _audioManagementCubit.state;
      if (currentState is! AudioManagementLoaded) {
        // Initialize the AudioManagementCubit properly
        _audioManagementCubit.initialize();

        // Wait a bit for the initialization to complete
        await Future.delayed(const Duration(milliseconds: 200));

        // Check if initialization was successful
        final newState = _audioManagementCubit.state;
        if (newState is! AudioManagementLoaded) {
          throw Exception('Failed to initialize audio management');
        }
      }

      // Load ayah audios for this surah if not already loaded
      await _audioManagementCubit.loadAyahAudios(
        reciterId,
        surahNumber,
        mode: mode,
      );

      // Wait a bit for the loading to complete
      await Future.delayed(const Duration(milliseconds: 100));

      // Get the current state to find the audio file path
      final updatedState = _audioManagementCubit.state;
      if (updatedState is AudioManagementLoaded) {
        final ayahAudios = updatedState.getAyahAudios(reciterId, surahNumber);

        if (ayahAudios.isNotEmpty) {
          // Find the specific ayah audio
          final ayahAudio = ayahAudios.firstWhere(
            (audio) => audio.ayahNumber == ayahNumber,
            orElse: () =>
                throw Exception('Ayah audio not found for ayah $ayahNumber'),
          );

          // Play the ayah using AudioPlayerService
          await _audioPlayerService.playAyah(
            filePath: ayahAudio.localPath,
            surahNumber: surahNumber,
            ayahNumber: ayahNumber,
            reciterId: reciterId,
            surahName: surahName,
          );

          // Return to initial state after successful playback start
          emit(AyahPlaybackInitial());
        } else {
          throw Exception(
            'No audio files available for surah $surahNumber. Make sure you have downloaded the audio for this reciter.',
          );
        }
      } else {
        throw Exception('Failed to initialize audio management state');
      }
    } catch (e) {
      emit(
        AyahPlaybackError(
          message: e.toString(),
          surahNumber: surahNumber,
          ayahNumber: ayahNumber,
        ),
      );
    }
  }

  /// Check if a specific ayah is currently playing
  bool isAyahPlaying({
    required int surahNumber,
    required int ayahNumber,
    required String reciterId,
  }) {
    final currentAudio = _audioPlayerService.currentPlayingAudio;
    final playerState = _audioPlayerService.currentPlayerState;

    return currentAudio != null &&
        currentAudio.surahNumber == surahNumber &&
        currentAudio.verseNumber == ayahNumber &&
        currentAudio.reciterId == reciterId &&
        playerState == AudioPlayerState.playing;
  }

  /// Check if a specific ayah is currently paused
  bool isAyahPaused({
    required int surahNumber,
    required int ayahNumber,
    required String reciterId,
  }) {
    final currentAudio = _audioPlayerService.currentPlayingAudio;
    final playerState = _audioPlayerService.currentPlayerState;

    return currentAudio != null &&
        currentAudio.surahNumber == surahNumber &&
        currentAudio.verseNumber == ayahNumber &&
        currentAudio.reciterId == reciterId &&
        playerState == AudioPlayerState.paused;
  }

  /// Check if a specific ayah is currently loading
  bool isAyahLoading({
    required int surahNumber,
    required int ayahNumber,
    required String reciterId,
  }) {
    final currentState = state;
    return currentState is AyahPlaybackLoading &&
        currentState.surahNumber == surahNumber &&
        currentState.ayahNumber == ayahNumber &&
        currentState.reciterId == reciterId;
  }
}
