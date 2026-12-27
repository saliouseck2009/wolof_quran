import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/arriving_audio.dart';
import '../../domain/entities/ayah_audio.dart';
import '../../domain/entities/audio_mode.dart';
import '../../l10n/generated/app_localizations.dart';
import '../cubits/surah_mini_player_cubit.dart';
import '../widgets/snackbar.dart';
import 'download_network_guard.dart';

/// Whether what is not on the phone is heard without downloading it first.
bool listensAtOnce(BuildContext context) =>
    context.read<SurahMiniPlayerCubit?>()?.listensAtOnce ?? false;

/// Plays a whole surah in the mini player, whatever of it is on the phone.
Future<void> listenToSurah(
  BuildContext context, {
  required String reciterId,
  required int surahNumber,
  required String surahName,
  bool expanded = false,
}) async {
  try {
    await context.read<SurahMiniPlayerCubit>().listenToSurah(
      reciterId: reciterId,
      surahNumber: surahNumber,
      surahName: surahName,
      expanded: expanded,
      ask: askMobileDataIn(context),
    );
  } catch (e) {
    if (!context.mounted) return;
    if (!isVoiceClosed(e)) return showListeningError(context, e);
    if (!await offerImamSarr(context) || !context.mounted) return;
    return listenToSurah(
      context,
      reciterId: imamSarrId,
      surahNumber: surahNumber,
      surahName: surahName,
      expanded: expanded,
    );
  }
}

/// Whether nothing was heard because this voice is no longer offered.
bool isVoiceClosed(Object error) =>
    error is FetchException && error.block == FetchBlock.closed;

/// Offers Imam Sarr for what is asked for now, without changing the setting.
Future<bool> offerImamSarr(BuildContext context) async {
  final localizations = AppLocalizations.of(context)!;
  final accepts = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(
        '${localizations.voiceClosed}\n\n'
        '${localizations.voiceClosedQuestion}',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: Text(localizations.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: Text(localizations.listenWithImamSarr),
        ),
      ],
    ),
  );
  return accepts ?? false;
}

/// The files of the verses [ayahs] of one surah, fetched under the eyes of the
/// person when they are not there. Null once they gave up, or were told why
/// the verses cannot come.
Future<List<AyahAudio>?> fetchVerses(
  BuildContext context, {
  required String reciterId,
  required int surahNumber,
  required Set<int> ayahs,
  AudioMode? mode,
}) async {
  final player = context.read<SurahMiniPlayerCubit>();
  try {
    return await showFetching(
      context,
      (onProgress, cancelled) => player.fetchVerses(
        reciterId,
        surahNumber,
        ayahs,
        mode: mode,
        ask: askMobileDataIn(context),
        onProgress: onProgress,
        cancelled: cancelled,
      ),
    );
  } catch (e) {
    if (context.mounted) showListeningError(context, e);
    return null;
  }
}

/// Runs [fetch], and shows its progress as soon as it tells any.
Future<T> showFetching<T>(
  BuildContext context,
  Future<T> Function(
    void Function(double progress) onProgress,
    Future<void> cancelled,
  )
  fetch,
) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final cancelled = Completer<void>();
  final progress = ValueNotifier<double>(0);
  Route<void>? dialog;
  try {
    return await fetch((value) {
      progress.value = value.clamp(0, 1).toDouble();
      if (dialog != null || cancelled.isCompleted || !navigator.mounted) return;
      final route = DialogRoute<void>(
        context: navigator.context,
        barrierDismissible: false,
        builder: (_) => _FetchingDialog(progress: progress),
      );
      dialog = route;
      unawaited(
        navigator.push(route).then((_) {
          dialog = null;
          if (!cancelled.isCompleted) cancelled.complete();
        }),
      );
    }, cancelled.future);
  } finally {
    final shown = dialog;
    if (shown != null && shown.isActive) navigator.removeRoute(shown);
  }
}

class _FetchingDialog extends StatelessWidget {
  const _FetchingDialog({required this.progress});

  final ValueNotifier<double> progress;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    return AlertDialog(
      content: ValueListenableBuilder<double>(
        valueListenable: progress,
        builder: (context, value, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(localizations.preparingAudio),
            const SizedBox(height: 16),
            LinearProgressIndicator(value: value == 0 ? null : value),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(localizations.cancel),
        ),
      ],
    );
  }
}

/// Asks in a sheet over this page; no once the page has gone.
Future<bool> Function(int bytes) askMobileDataIn(BuildContext context) =>
    (bytes) async =>
        context.mounted &&
        await DownloadNetworkGuard.confirmListening(context, bytes: bytes);

void showListeningError(BuildContext context, Object error) {
  final localizations = AppLocalizations.of(context)!;
  CustomSnackbar.showErrorSnackbar(
    context,
    error is FetchException
        ? fetchBlockMessage(localizations, error.block)
        : localizations.audioFileNotFound,
    duration: 3,
  );
}

String fetchBlockMessage(AppLocalizations localizations, FetchBlock block) =>
    switch (block) {
      FetchBlock.offline => localizations.listeningNeedsConnection,
      FetchBlock.mobileData => localizations.listeningNeedsMobileData,
      FetchBlock.unavailable => localizations.audioNotYetAvailable,
      FetchBlock.closed => localizations.voiceClosed,
      FetchBlock.noSpace => localizations.notEnoughStorage,
      FetchBlock.failed => localizations.downloadFailed,
    };

/// As shown to the person: never less than what will be used.
int megabytesOf(int bytes) => (bytes / 1e6).ceil();
