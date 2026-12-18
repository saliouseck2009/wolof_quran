import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/services/tafsir_verse_player.dart';
import '../../../service_locator.dart';
import 'quiz_text_styles.dart';

/// « Écouter l'explication en wolof »: the tafsir of one verse, shown only
/// when its surah is downloaded (decision Q10 of phase 3). The tafsir that
/// was playing stays paused afterwards.
class TafsirVerseChip extends StatefulWidget {
  const TafsirVerseChip({
    super.key,
    required this.surah,
    required this.ayah,
    required this.label,
    this.player,
  });

  final int surah;
  final int ayah;
  final String label;

  /// The registered player when null; no chip without one (tests).
  final TafsirVersePlayer? player;

  @override
  State<TafsirVerseChip> createState() => _TafsirVerseChipState();
}

class _TafsirVerseChipState extends State<TafsirVerseChip> {
  late final TafsirVersePlayer? _player =
      widget.player ??
      (locator.isRegistered<TafsirVersePlayer>()
          ? locator<TafsirVersePlayer>()
          : null);
  late final Future<bool> _available = _player == null
      ? Future.value(false)
      : _player.file(widget.surah, widget.ayah).then((file) => file != null);
  bool _playing = false;

  @override
  void dispose() {
    if (_playing) unawaited(_player?.stop());
    super.dispose();
  }

  Future<void> _toggle() async {
    final player = _player;
    if (player == null) return;
    if (_playing) {
      await player.stop();
      return;
    }
    setState(() => _playing = true);
    await player.play(widget.surah, widget.ayah);
    if (mounted) setState(() => _playing = false);
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return FutureBuilder<bool>(
      future: _available,
      builder: (context, snapshot) {
        if (snapshot.data != true) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              button: true,
              child: InkWell(
                key: const ValueKey('tafsir-verse-chip'),
                borderRadius: BorderRadius.circular(999),
                onTap: () => unawaited(_toggle()),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 40),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: c.greenLight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _playing
                            ? Icons.stop_rounded
                            : Icons.headphones_rounded,
                        size: 18,
                        color: c.greenDark,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          widget.label,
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
            ),
          ),
        );
      },
    );
  }
}
