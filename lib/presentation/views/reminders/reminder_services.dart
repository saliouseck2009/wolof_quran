import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/reading/local_date.dart';
import '../../../core/services/reminder_audio.dart';
import '../../../domain/repositories/reciter_repository.dart';
import '../../../domain/repositories/quiz/quiz_rules_repository.dart';
import '../../../domain/repositories/reminder_repository.dart';
import '../../../service_locator.dart';
import '../../cubits/audio_availability_cubit.dart';
import '../../utils/listening.dart';
import '../../widgets/audio_download_to_play_modal.dart';
import 'reminder_texts.dart';

/// What the reminder screens need; tests give their own.
class ReminderServices {
  const ReminderServices({
    required this.repository,
    required this.rules,
    required this.audio,
    required this.today,
    required this.offerTafsirDownload,
  });

  final ReminderRepository repository;
  final QuizRulesRepository rules;
  final ReminderAudio audio;

  /// Local date of today, `2026-12-19`.
  final String Function() today;

  /// Fetches the Wolof tafsir of these verses, or offers to download their
  /// surah, as everywhere in the app; true once it is there.
  final Future<bool> Function(BuildContext context, int surah, Set<int> ayahs)
  offerTafsirDownload;

  static ReminderServices get registered => ReminderServices(
    repository: locator<ReminderRepository>(),
    rules: locator<QuizRulesRepository>(),
    audio: locator<ReminderAudio>(),
    today: () => LocalDate.today().toIso(),
    offerTafsirDownload: _offerTafsirDownload,
  );

  static Future<bool> _offerTafsirDownload(
    BuildContext context,
    int surah,
    Set<int> ayahs,
  ) async {
    // The explanation in Wolof, whoever recites the Quran in the app.
    final reciterId = await locator<ReciterRepository>().imamId();
    if (!context.mounted) return false;
    if (listensAtOnce(context)) {
      final files = await fetchVerses(
        context,
        reciterId: reciterId,
        surahNumber: surah,
        ayahs: ayahs,
      );
      return files != null;
    }
    var remote = true;
    try {
      remote = context.read<AudioAvailabilityCubit>().state.isSurahAvailable(
        reciterId,
        surah,
      );
    } catch (_) {
      // No availability known here: offer the download anyway.
    }
    final choice = await showAudioDownloadToPlayModal(
      context: context,
      reciterId: reciterId,
      surahNumber: surah,
      surahName: reminderSurahName(
        surah,
        Localizations.localeOf(context).languageCode,
      ),
      isAvailableRemotely: remote,
    );
    return choice == AudioDownloadChoice.downloaded;
  }
}
