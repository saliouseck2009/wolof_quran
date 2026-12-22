import 'dart:async';

import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/services/reminder_audio.dart';
import '../../../core/services/tafsir_verse_player.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import 'quiz_text_styles.dart';

enum SurahTestVerseTone { plain, right, wrong }

/// A verse to read after an answer: its reference, its texts, its
/// recitation and, when its surah is downloaded, its tafsir.
class SurahTestVerseCard extends StatelessWidget {
  const SurahTestVerseCard({
    super.key,
    required this.surah,
    required this.ayah,
    required this.reference,
    this.french,
    required this.texts,
    required this.audio,
    this.tone = SurahTestVerseTone.plain,
    this.badges = const [],
  });

  final int surah;
  final int ayah;

  /// « Al-Mulk · 67:3 ».
  final String reference;

  /// Its translation, when the game has it.
  final String? french;
  final QuizTexts texts;
  final ReminderAudio? audio;
  final SurahTestVerseTone tone;

  /// « BONNE RÉPONSE », « NOUVEAU », « TON CHOIX » and their colours.
  final List<(String, Color, Color)> badges;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final (border, fill) = switch (tone) {
      SurahTestVerseTone.plain => (null, c.surface),
      SurahTestVerseTone.right => (c.success, const Color(0xFFF0FAF4)),
      SurahTestVerseTone.wrong => (c.error, const Color(0xFFFFF4F2)),
    };
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(20),
        border: border == null ? null : Border.all(color: border, width: 2),
      ),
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
          if (french case final french?) ...[
            const SizedBox(height: 6),
            Text(
              french,
              style: QuizTextStyles.poppins(
                size: 14,
                color: c.inkBody,
                height: 1.5,
              ),
            ),
          ],
          if (audio case final audio?)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: SurahTestVerseAudio(
                surah: surah,
                ayah: ayah,
                texts: texts,
                audio: audio,
              ),
            ),
        ],
      ),
    );
  }
}

/// « Écouter » and « Écouter le tafsir » of a verse, one sound at a time.
class SurahTestVerseAudio extends StatefulWidget {
  const SurahTestVerseAudio({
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
  State<SurahTestVerseAudio> createState() => _SurahTestVerseAudioState();
}

class _SurahTestVerseAudioState extends State<SurahTestVerseAudio> {
  late final Future<TafsirVerseFile?> _tafsir = widget.tafsir
      ? widget.audio.tafsirFile(widget.surah, widget.ayah)
      : Future.value();

  String get _key => '${widget.surah}:${widget.ayah}';

  Future<void> _recite(bool playing) async {
    if (playing) return widget.audio.stop();
    final ok = await widget.audio.playRecitation(
      _key,
      widget.surah,
      widget.ayah,
      widget.ayah,
    );
    if (ok || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(widget.texts.of(QuizTextKeys.epreuveSonIndisponible)),
        ),
      );
  }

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
          _chip(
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
                : _chip(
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

  Widget _chip({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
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
              Icon(icon, size: 18, color: c.greenDark),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: QuizTextStyles.poppins(
                    size: 13,
                    weight: FontWeight.w700,
                    color: c.greenDark,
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
