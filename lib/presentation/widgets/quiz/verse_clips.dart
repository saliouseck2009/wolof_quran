import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/services/quiz_clip_player.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/surah_sound.dart';
import 'quiz_buttons.dart';
import 'quiz_card.dart';
import 'quiz_text_styles.dart';
import 'quiz_verse_card.dart';
import 'quiz_wave.dart';
import 'verse_sound_bar.dart';

// The voice of the imam in the mastery path by ear: a verse to discover, a
// translation to recognize, translations to choose from.

/// Plays [path], and says so when it cannot be heard.
Future<void> playVerseClip(
  BuildContext context,
  QuizClipPlayer clips,
  QuizTexts texts, {
  required String id,
  required String path,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  if (await clips.play(id, path)) return;
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(content: Text(texts.of(QuizTextKeys.oreilleSonIndisponible))),
    );
}

/// Starts [play] once the widget is on screen, unless a screen reader is
/// speaking then. Stops the [ids] of the widget when it goes away.
mixin _Clips<W extends StatefulWidget> on State<W> {
  QuizClipPlayer get clips;

  /// The clips of this widget.
  bool owns(String id);

  void playFirst(VoidCallback play) =>
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && !MediaQuery.accessibleNavigationOf(context)) play();
      });

  @override
  void dispose() {
    final clips = this.clips;
    // Not while the tree is closed: others listen to the player.
    scheduleMicrotask(() {
      final id = clips.playing.value;
      if (id != null && owns(id)) unawaited(clips.stop(id));
    });
    super.dispose();
  }
}

/// The two sounds of a verse, and what a touch does with them.
mixin _VerseSounds<W extends StatefulWidget> on _Clips<W> {
  /// `67:3`.
  String get reference;
  VerseSound get sound;
  QuizTexts get texts;

  String get _whole => 'whole:$reference';
  String get _wolof => 'wolof:$reference';

  @override
  bool owns(String id) => id == _whole || id == _wolof;

  void _play(String id, String path) =>
      unawaited(playVerseClip(context, clips, texts, id: id, path: path));

  void _touch(String id, String path) =>
      clips.playing.value == id ? unawaited(clips.stop()) : _play(id, path);
}

/// « Verset et traduction » and « Traduction seule » under a verse.
class VerseClipChips extends StatefulWidget {
  const VerseClipChips({
    super.key,
    required this.reference,
    required this.sound,
    required this.texts,
    required this.clips,
  });

  /// `67:3`.
  final String reference;
  final VerseSound sound;
  final QuizTexts texts;
  final QuizClipPlayer clips;

  @override
  State<VerseClipChips> createState() => _VerseClipChipsState();
}

class _VerseClipChipsState extends State<VerseClipChips>
    with _Clips, _VerseSounds {
  @override
  QuizClipPlayer get clips => widget.clips;
  @override
  String get reference => widget.reference;
  @override
  VerseSound get sound => widget.sound;
  @override
  QuizTexts get texts => widget.texts;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<String?>(
    valueListenable: clips.playing,
    builder: (context, playing, _) {
      Widget chip(String id, String path, IconData icon, QuizTextKey label) =>
          QuizSoundChip(
            key: ValueKey(id),
            icon: playing == id ? Icons.stop_rounded : icon,
            label: texts.of(label),
            onTap: () => _touch(id, path),
          );
      return Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (sound.whole case final whole?)
            chip(
              _whole,
              whole,
              Icons.play_arrow_rounded,
              QuizTextKeys.oreilleEcouterVerset,
            ),
          chip(
            _wolof,
            sound.wolof,
            Icons.headphones_rounded,
            QuizTextKeys.oreilleEcouterTraduction,
          ),
        ],
      );
    },
  );
}

/// The same two sounds under a verse shown alone, heard as soon as it
/// appears.
class VerseClipBar extends StatefulWidget {
  const VerseClipBar({
    super.key,
    required this.reference,
    required this.sound,
    required this.texts,
    required this.clips,
  });

  /// `67:3`.
  final String reference;
  final VerseSound sound;
  final QuizTexts texts;
  final QuizClipPlayer clips;

  @override
  State<VerseClipBar> createState() => _VerseClipBarState();
}

class _VerseClipBarState extends State<VerseClipBar> with _Clips, _VerseSounds {
  @override
  QuizClipPlayer get clips => widget.clips;
  @override
  String get reference => widget.reference;
  @override
  VerseSound get sound => widget.sound;
  @override
  QuizTexts get texts => widget.texts;

  @override
  void initState() {
    super.initState();
    final VerseSound(:whole, :wolof) = sound;
    playFirst(
      () => whole == null ? _play(_wolof, wolof) : _play(_whole, whole),
    );
  }

  @override
  Widget build(BuildContext context) {
    final VerseSound(:whole, :wolof) = sound;
    final translation = VerseSoundAction(
      id: _wolof,
      label: texts.of(QuizTextKeys.oreilleEcouterTraduction),
      onTap: () => _touch(_wolof, wolof),
    );
    return VerseSoundBar(
      playing: clips.playing,
      heard: clips.heard,
      main: whole == null
          ? translation
          : VerseSoundAction(
              id: _whole,
              label: texts.of(QuizTextKeys.oreilleEcouterVerset),
              onTap: () => _touch(_whole, whole),
            ),
      other: whole == null ? null : translation,
    );
  }
}

/// The translation asked about: heard at once, then as often as wanted.
class VerseClipCue extends StatefulWidget {
  const VerseClipCue({
    super.key,
    required this.id,
    required this.path,
    required this.texts,
    required this.clips,
  });

  final String id;
  final String path;
  final QuizTexts texts;
  final QuizClipPlayer clips;

  @override
  State<VerseClipCue> createState() => _VerseClipCueState();
}

class _VerseClipCueState extends State<VerseClipCue> with _Clips {
  @override
  QuizClipPlayer get clips => widget.clips;

  @override
  bool owns(String id) => id == widget.id;

  @override
  void initState() {
    super.initState();
    playFirst(_play);
  }

  void _play() => unawaited(
    playVerseClip(
      context,
      clips,
      widget.texts,
      id: widget.id,
      path: widget.path,
    ),
  );

  @override
  Widget build(BuildContext context) => _ClipRow(
    id: widget.id,
    clips: clips,
    size: 56,
    onTap: (playing) => playing ? clips.stop() : _play(),
    label: widget.texts.of(QuizTextKeys.oreilleEcouter),
  );
}

/// Translations to hear and one to choose. A touch plays one and selects
/// it; the button answers.
class VerseClipChoices extends StatefulWidget {
  const VerseClipChoices({
    super.key,
    required this.id,
    required this.paths,
    required this.texts,
    required this.clips,
    required this.onChosen,
  });

  /// Starts the id of each clip.
  final String id;

  /// In the order of the choices.
  final List<String> paths;
  final QuizTexts texts;
  final QuizClipPlayer clips;

  /// Null once answered.
  final ValueChanged<int>? onChosen;

  static const letters = ['A', 'B', 'C', 'D'];

  @override
  State<VerseClipChoices> createState() => _VerseClipChoicesState();
}

class _VerseClipChoicesState extends State<VerseClipChoices> with _Clips {
  int? _selected;

  @override
  QuizClipPlayer get clips => widget.clips;

  @override
  bool owns(String id) => id.startsWith('${widget.id}-');

  void _touch(int i, bool playing) {
    if (playing) {
      unawaited(clips.stop());
      return;
    }
    setState(() => _selected = i);
    unawaited(
      playVerseClip(
        context,
        clips,
        widget.texts,
        id: '${widget.id}-$i',
        path: widget.paths[i],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final selected = _selected;
    final onChosen = widget.onChosen;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.paths.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: quizChoiceDecoration(
                c,
                selected: i == selected,
                radius: 18,
              ),
              child: _ClipRow(
                key: ValueKey('clip-$i'),
                id: '${widget.id}-$i',
                clips: clips,
                size: 48,
                selected: i == selected,
                onTap: onChosen == null
                    ? null
                    : (playing) => _touch(i, playing),
                label: widget.texts.of(QuizTextKeys.oreilleChoix, {
                  'lettre': VerseClipChoices.letters[i],
                }),
              ),
            ),
          ),
        const SizedBox(height: 4),
        QuizPrimaryButton(
          key: const ValueKey('clip-choose'),
          label: selected == null
              ? widget.texts.of(QuizTextKeys.oreilleChoixAide)
              : widget.texts.of(QuizTextKeys.oreilleChoisir, {
                  'lettre': VerseClipChoices.letters[selected],
                }),
          onPressed: selected == null || onChosen == null
              ? null
              : () => onChosen(selected),
        ),
      ],
    );
  }
}

/// A button that plays or stops, the name of the sound and its wave. All of
/// it can be touched.
class _ClipRow extends StatelessWidget {
  const _ClipRow({
    super.key,
    required this.id,
    required this.clips,
    required this.size,
    required this.onTap,
    required this.label,
    this.selected,
  });

  final String id;
  final QuizClipPlayer clips;
  final double size;

  /// Told whether it is playing.
  final ValueChanged<bool>? onTap;
  final String label;

  /// For a choice.
  final bool? selected;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return ValueListenableBuilder<String?>(
      valueListenable: clips.playing,
      builder: (context, current, _) {
        final playing = current == id;
        return Semantics(
          container: true,
          button: true,
          selected: selected,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap == null ? null : () => onTap!(playing),
            child: Row(
              children: [
                Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    color: c.greenFill,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    playing ? Icons.stop_rounded : Icons.play_arrow_rounded,
                    color: c.onFill,
                    size: size * 0.55,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: QuizTextStyles.poppins(
                          size: 14,
                          weight: FontWeight.w700,
                          color: selected == true ? c.green : c.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      ValueListenableBuilder<double>(
                        valueListenable: clips.heard,
                        builder: (context, heard, _) =>
                            QuizWave(progress: playing ? heard : 0, height: 26),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
