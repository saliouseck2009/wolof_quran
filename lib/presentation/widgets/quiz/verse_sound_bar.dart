import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/services/reminder_audio.dart';
import '../../../core/services/tafsir_verse_player.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import 'quiz_text_styles.dart';
import 'quiz_verse_card.dart';
import 'quiz_wave.dart';

/// A sound of a [VerseSoundBar].
class VerseSoundAction {
  const VerseSoundAction({
    required this.id,
    required this.label,
    required this.onTap,
  });

  /// What the player says it plays.
  final String id;
  final String label;

  /// Plays it, or stops it when it is playing.
  final VoidCallback onTap;
}

/// The sounds of a verse shown alone: a round button for the main one, the
/// wave of what plays, and a pill for the other.
class VerseSoundBar extends StatelessWidget {
  const VerseSoundBar({
    super.key,
    required this.playing,
    required this.heard,
    required this.main,
    this.other,
  });

  /// The [VerseSoundAction.id] that plays, and how much of it was heard.
  final ValueListenable<String?> playing;
  final ValueListenable<double> heard;
  final VerseSoundAction main;
  final VerseSoundAction? other;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
    valueListenable: playing,
    builder: (context, current, _) {
      final c = QuizColors.of(context);
      final active = current == main.id || current == other?.id;
      return LayoutBuilder(
        builder: (context, constraints) => Row(
          children: [
            _RoundButton(
              key: ValueKey(main.id),
              action: main,
              playing: current == main.id,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ExcludeSemantics(
                child: ValueListenableBuilder<double>(
                  valueListenable: heard,
                  builder: (context, heard, _) => QuizWave(
                    progress: active ? heard : 0,
                    height: 34,
                    inactive: c.leaf.wave,
                  ),
                ),
              ),
            ),
            if (other case final other?) ...[
              const SizedBox(width: 20),
              // The wave keeps a little room beside a large text.
              ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: (constraints.maxWidth - 124).clamp(
                    0,
                    double.infinity,
                  ),
                ),
                child: _Pill(
                  key: ValueKey(other.id),
                  action: other,
                  playing: current == other.id,
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({super.key, required this.action, required this.playing});

  final VerseSoundAction action;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Semantics(
      container: true,
      button: true,
      label: action.label,
      child: Material(
        color: c.greenFill,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: action.onTap,
          child: SizedBox.square(
            dimension: 52,
            child: Icon(
              playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
              color: c.onFill,
              size: 30,
            ),
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({super.key, required this.action, required this.playing});

  final VerseSoundAction action;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Semantics(
      container: true,
      button: true,
      child: Material(
        color: c.surface,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: action.onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  playing ? Icons.stop_rounded : Icons.headphones_rounded,
                  size: 17,
                  color: c.greenInk,
                ),
                const SizedBox(width: 7),
                Flexible(
                  child: Text(
                    action.label,
                    style: QuizTextStyles.poppins(
                      size: 12.5,
                      weight: FontWeight.w700,
                      color: c.greenInk,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The recitation of a verse shown alone and, when its surah is downloaded,
/// its tafsir.
class VerseRecitationBar extends StatefulWidget {
  const VerseRecitationBar({
    super.key,
    required this.surah,
    required this.ayah,
    required this.texts,
    required this.audio,
  });

  final int surah;
  final int ayah;
  final QuizTexts texts;
  final ReminderAudio audio;

  @override
  State<VerseRecitationBar> createState() => _VerseRecitationBarState();
}

class _VerseRecitationBarState extends State<VerseRecitationBar> {
  late final Future<TafsirVerseFile?> _tafsir = widget.audio.tafsirFile(
    widget.surah,
    widget.ayah,
  );

  void _touch(String id, Future<void> Function() play) => unawaited(
    widget.audio.playing.value == id ? widget.audio.stop() : play(),
  );

  @override
  Widget build(BuildContext context) {
    final VerseRecitationBar(:surah, :ayah, :texts, :audio) = widget;
    final recitation = 'recitation:$surah:$ayah';
    final tafsir = 'tafsir:$surah:$ayah';
    return FutureBuilder<TafsirVerseFile?>(
      future: _tafsir,
      builder: (context, file) => VerseSoundBar(
        playing: audio.playing,
        heard: audio.heard,
        main: VerseSoundAction(
          id: recitation,
          label: texts.of(QuizTextKeys.epreuveEcouter),
          onTap: () => _touch(
            recitation,
            () => playVerseRecitation(context, audio, texts, surah, ayah),
          ),
        ),
        other: file.data == null
            ? null
            : VerseSoundAction(
                id: tafsir,
                label: texts.of(QuizTextKeys.questionEcouterTafsir),
                onTap: () =>
                    _touch(tafsir, () => audio.playTafsir(surah, ayah)),
              ),
      ),
    );
  }
}
