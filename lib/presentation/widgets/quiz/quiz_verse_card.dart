import 'dart:async';

import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/services/reminder_audio.dart';
import '../../../core/services/tafsir_verse_player.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import 'quiz_text_styles.dart';

enum QuizVerseTone { plain, right, wrong }

/// The card of an answer: outlined when it was right or wrong.
BoxDecoration quizVerseDecoration(QuizColors c, QuizVerseTone tone) {
  final (border, fill) = switch (tone) {
    QuizVerseTone.plain => (null, c.surface),
    QuizVerseTone.right => (c.success, c.rightCard),
    QuizVerseTone.wrong => (c.error, c.wrongCard),
  };
  return BoxDecoration(
    color: fill,
    borderRadius: BorderRadius.circular(20),
    border: border == null ? null : Border.all(color: border, width: 2),
  );
}

/// A verse to read after an answer: its reference, its texts, its
/// recitation and, when its surah is downloaded, its tafsir.
class QuizVerseCard extends StatelessWidget {
  const QuizVerseCard({
    super.key,
    required this.surah,
    required this.ayah,
    required this.reference,
    this.translation,
    required this.texts,
    required this.audio,
    this.sound,
    this.tone = QuizVerseTone.plain,
    this.badges = const [],
  });

  final int surah;
  final int ayah;

  /// « Al-Mulk · 67:3 ».
  final String reference;

  /// Its translation, when the game has it.
  final String? translation;
  final QuizTexts texts;
  final ReminderAudio? audio;

  /// Replaces the sounds of [audio].
  final Widget? sound;
  final QuizVerseTone tone;

  /// « BONNE RÉPONSE », « NOUVEAU », « TON CHOIX » and their colours.
  final List<(String, Color, Color)> badges;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: quizVerseDecoration(c, tone),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                reference.toUpperCase(),
                style: QuizTextStyles.poppins(
                  size: 12.5,
                  weight: FontWeight.w700,
                  color: c.onHint,
                ),
              ),
              for (final (label, background, foreground) in badges)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    label,
                    style: QuizTextStyles.poppins(
                      size: 10.5,
                      weight: FontWeight.w700,
                      color: foreground,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            quran.getVerse(surah, ayah),
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.right,
            style: QuizTextStyles.arabic(size: 24, color: c.ink),
          ),
          if (translation case final translation?) ...[
            const SizedBox(height: 6),
            Text(
              translation,
              style: QuizTextStyles.poppins(
                size: 14,
                color: c.inkBody,
                height: 1.5,
              ),
            ),
          ],
          if (sound != null || audio != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child:
                  sound ??
                  QuizVerseAudio(
                    surah: surah,
                    ayah: ayah,
                    texts: texts,
                    audio: audio!,
                  ),
            ),
        ],
      ),
    );
  }
}

/// Recites a verse as `recitation:<surah>:<ayah>`, and says so when it cannot
/// be heard.
Future<void> playVerseRecitation(
  BuildContext context,
  ReminderAudio audio,
  QuizTexts texts,
  int surah,
  int ayah,
) async {
  final messenger = ScaffoldMessenger.of(context);
  if (await audio.playRecitation('$surah:$ayah', surah, ayah, ayah)) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(texts.of(QuizTextKeys.epreuveSonIndisponible))),
    );
}

/// « Écouter » and « Écouter le tafsir » of a verse, one sound at a time.
class QuizVerseAudio extends StatefulWidget {
  const QuizVerseAudio({
    super.key,
    required this.surah,
    required this.ayah,
    required this.texts,
    required this.audio,
    this.tafsir = true,
  });

  final int surah;
  final int ayah;
  final QuizTexts texts;
  final ReminderAudio audio;

  /// Offers the tafsir too: it would give away an answer to come.
  final bool tafsir;

  @override
  State<QuizVerseAudio> createState() => _QuizVerseAudioState();
}

class _QuizVerseAudioState extends State<QuizVerseAudio> {
  late final Future<TafsirVerseFile?> _tafsir = widget.tafsir
      ? widget.audio.tafsirFile(widget.surah, widget.ayah)
      : Future.value();

  String get _key => '${widget.surah}:${widget.ayah}';

  Future<void> _recite(bool playing) => playing
      ? widget.audio.stop()
      : playVerseRecitation(
          context,
          widget.audio,
          widget.texts,
          widget.surah,
          widget.ayah,
        );

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
    valueListenable: widget.audio.playing,
    builder: (context, current, _) {
      final reciting = current == 'recitation:$_key';
      final explaining = current == 'tafsir:$_key';
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          QuizSoundChip(
            icon: reciting ? Icons.stop_rounded : Icons.play_arrow_rounded,
            label: widget.texts.of(
              reciting
                  ? QuizTextKeys.epreuveArreter
                  : QuizTextKeys.epreuveEcouter,
            ),
            onTap: () => unawaited(_recite(reciting)),
          ),
          FutureBuilder<TafsirVerseFile?>(
            future: _tafsir,
            builder: (context, snapshot) => snapshot.data == null
                ? const SizedBox.shrink()
                : QuizSoundChip(
                    icon: explaining
                        ? Icons.stop_rounded
                        : Icons.headphones_rounded,
                    label: widget.texts.of(QuizTextKeys.questionEcouterTafsir),
                    onTap: () => unawaited(
                      explaining
                          ? widget.audio.stop()
                          : widget.audio.playTafsir(widget.surah, widget.ayah),
                    ),
                  ),
          ),
        ],
      );
    },
  );
}

/// A sound to play or to stop under a verse.
class QuizSoundChip extends StatelessWidget {
  const QuizSoundChip({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Semantics(
      container: true,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: c.border, width: 1.5),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18, color: c.greenInk),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: QuizTextStyles.poppins(
                    size: 13,
                    weight: FontWeight.w700,
                    color: c.greenInk,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
