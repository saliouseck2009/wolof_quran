import 'dart:developer';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/corrected_surah_audio.dart';
import '../../domain/repositories/corrected_audio_repository.dart';

class CorrectedAudioState extends Equatable {
  /// The surahs of this phone that still have their old files.
  final List<CorrectedSurahAudio> outdated;

  /// Those for which the person closed the message.
  final Set<int> dismissed;

  const CorrectedAudioState({
    this.outdated = const [],
    this.dismissed = const {},
  });

  CorrectedSurahAudio? correctionOf(int surahNumber) {
    for (final correction in outdated) {
      if (correction.surahNumber == surahNumber) return correction;
    }
    return null;
  }

  /// The surahs the message speaks about.
  List<CorrectedSurahAudio> get toAnnounce => [
    for (final correction in outdated)
      if (!dismissed.contains(correction.surahNumber)) correction,
  ];

  @override
  List<Object?> get props => [outdated, dismissed];
}

/// Tells which downloaded surahs of a reciter have a corrected audio online.
class CorrectedAudioCubit extends Cubit<CorrectedAudioState> {
  final CorrectedAudioRepository _repository;
  final String _reciterId;

  CorrectedAudioCubit(this._repository, this._reciterId)
    : super(const CorrectedAudioState());

  Future<void> refresh() async {
    try {
      final outdated = await _repository.outdatedSurahs(_reciterId);
      final dismissed = await _repository.dismissedSurahs(_reciterId, outdated);
      if (isClosed) return;
      emit(CorrectedAudioState(outdated: outdated, dismissed: dismissed));
    } catch (e) {
      log('Corrected audio not checked: $e');
    }
  }

  /// The new files of this surah are on the phone.
  void surahUpdated(int surahNumber) {
    emit(
      CorrectedAudioState(
        outdated: [
          for (final correction in state.outdated)
            if (correction.surahNumber != surahNumber) correction,
        ],
        dismissed: state.dismissed,
      ),
    );
  }

  /// Closes the message for good. The surahs keep their mark in the list.
  Future<void> dismiss() async {
    final announced = state.toAnnounce;
    final surahs = {for (final item in announced) item.surahNumber};
    emit(
      CorrectedAudioState(
        outdated: state.outdated,
        dismissed: {...state.dismissed, ...surahs},
      ),
    );
    try {
      await _repository.dismiss(_reciterId, announced);
    } catch (e) {
      log('Corrected audio message not remembered as closed: $e');
    }
  }
}
