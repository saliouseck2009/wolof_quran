import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/navigation/surah_detail_arguments.dart';
import '../../../core/services/tafsir_verse_player.dart';
import '../../utils/home_card_colors.dart';
import '../../../domain/entities/audio_mode.dart';
import '../../../domain/entities/reminders/reminder_card.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/quran_settings_cubit.dart';
import 'reminder_services.dart';
import 'reminder_texts.dart';

/// FunRappelTafsir: the Wolof tafsir of the card's verses, verse by verse.
/// Those that are not on the phone are fetched first, or the app's usual
/// download window opens (Q8).
Future<void> showReminderTafsirSheet(
  BuildContext context, {
  required ReminderCard card,
  required ReminderServices services,
}) async {
  final ayahs = {
    for (var ayah = card.startAyah; ayah <= card.endAyah; ayah++) ayah,
  };
  final files = await Future.wait([
    for (final ayah in ayahs) services.audio.tafsirFile(card.surah, ayah),
  ]);
  if (!context.mounted) return;
  if (files.contains(null)) {
    final isThere = await services.offerTafsirDownload(
      context,
      card.surah,
      ayahs,
    );
    if (!context.mounted) return;
    // What is there can be heard all the same.
    if (!isThere && files.first == null) return;
  }
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Theme.of(context).colorScheme.surface,
    builder: (_) => ReminderTafsirSheet(card: card, services: services),
  );
  await services.audio.stop();
}

class ReminderTafsirSheet extends StatefulWidget {
  const ReminderTafsirSheet({
    super.key,
    required this.card,
    required this.services,
  });

  final ReminderCard card;
  final ReminderServices services;

  @override
  State<ReminderTafsirSheet> createState() => _ReminderTafsirSheetState();
}

class _ReminderTafsirSheetState extends State<ReminderTafsirSheet> {
  late final Future<List<TafsirVerseFile?>> _files = Future.wait([
    for (var ayah = widget.card.startAyah; ayah <= widget.card.endAyah; ayah++)
      widget.services.audio.tafsirFile(widget.card.surah, ayah),
  ]);

  static bool _isWolofAlone(TafsirVerseFile? file) =>
      wolofArchiveIds.any((id) => file?.path.contains('/$id/') ?? false);

  static String _duration(Duration? value) {
    if (value == null) return '';
    final seconds = value.inSeconds;
    return '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
  }

  Future<void> _toggle(int ayah) async {
    final audio = widget.services.audio;
    if (audio.playing.value == 'tafsir:${widget.card.surah}:$ayah') {
      await audio.stop();
      return;
    }
    final ok = await audio.playTafsir(widget.card.surah, ayah);
    if (!ok && mounted) {
      final l = AppLocalizations.of(context)!;
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.dailyReminderUnavailable)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    final card = widget.card;
    final wolofOnly =
        context.watch<QuranSettingsCubit?>()?.state.audioModeOf(imamSarrId) ==
        AudioMode.wolofOnly;
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.8,
        ),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          children: [
            Row(
              children: [
                Icon(Icons.headphones, color: homeAccentColor(colors)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    l.reminderTafsirTitle,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: homeAccentColor(colors).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    reminderVerses(
                      card,
                      Localizations.localeOf(context).languageCode,
                    ),
                    style: TextStyle(
                      color: homeAccentInk(colors),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<TafsirVerseFile?>>(
              future: _files,
              builder: (context, snapshot) => Text(
                wolofOnly || (snapshot.data ?? const []).any(_isWolofAlone)
                    ? l.reminderTafsirHintWolof
                    : l.reminderTafsirHint,
                style: TextStyle(color: colors.onSurfaceVariant),
              ),
            ),
            const SizedBox(height: 12),
            FutureBuilder<List<TafsirVerseFile?>>(
              future: _files,
              builder: (context, snapshot) {
                final files = snapshot.data;
                return ValueListenableBuilder<String?>(
                  valueListenable: widget.services.audio.playing,
                  builder: (context, playing, _) => Column(
                    children: [
                      for (
                        var ayah = card.startAyah;
                        ayah <= card.endAyah;
                        ayah++
                      )
                        _VerseRow(
                          label: l.verseLabel(ayah),
                          duration: _duration(
                            files?[ayah - card.startAyah]?.duration,
                          ),
                          playing: playing == 'tafsir:${card.surah}:$ayah',
                          onTap: () => _toggle(ayah),
                        ),
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () {
                final navigator = Navigator.of(context);
                navigator.pop();
                navigator.pushNamed(
                  '/surah-detail',
                  arguments: SurahDetailArguments(
                    surahNumber: card.surah,
                    initialAyahNumber: card.startAyah,
                  ),
                );
              },
              icon: const Icon(Icons.menu_book_outlined),
              label: Text(l.reminderOpenInQuran),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VerseRow extends StatelessWidget {
  const _VerseRow({
    required this.label,
    required this.duration,
    required this.playing,
    required this.onTap,
  });

  final String label;
  final String duration;
  final bool playing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: playing
            ? homeAccentColor(colors).withValues(alpha: 0.14)
            : colors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: homeAccentColor(colors),
                  foregroundColor: Colors.white,
                  child: Icon(playing ? Icons.stop_rounded : Icons.play_arrow),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(duration),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
