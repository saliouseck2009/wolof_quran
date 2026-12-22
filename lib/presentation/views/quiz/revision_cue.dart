import 'dart:async';

import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/services/audio_coordinator.dart';
import '../../../core/services/quiz_recitation_player.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../service_locator.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../../widgets/quiz/quiz_verse_box.dart';
import 'devine_audio_controller.dart';

/// A revision shows the verse in Arabic or replays a cached Devine excerpt.
class RevisionCue extends StatefulWidget {
  const RevisionCue({
    super.key,
    required this.item,
    required this.texts,
    required this.onAnswerReady,
  });

  final QuizItem item;
  final QuizTexts texts;
  final ValueChanged<bool> onAnswerReady;

  @override
  State<RevisionCue> createState() => _RevisionCueState();
}

class _RevisionCueState extends State<RevisionCue> {
  QuizAudioLease? lease;
  bool audioReady = false;
  bool showArabic = false;
  bool offerReading = false;

  bool get needsAudio =>
      widget.item.game == 'devine' && widget.item.context['mode'] == 'ecoute';

  @override
  void initState() {
    super.initState();
    _notifyReady(!needsAudio);
    if (needsAudio) unawaited(_play());
  }

  @override
  void didUpdateWidget(covariant RevisionCue oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.item.questionId == widget.item.questionId) return;
    unawaited(lease?.release());
    lease = null;
    audioReady = false;
    showArabic = false;
    offerReading = false;
    _notifyReady(!needsAudio);
    if (needsAudio) unawaited(_play());
  }

  void _notifyReady(bool ready) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onAnswerReady(ready);
    });
  }

  Future<void> _play() async {
    try {
      final controller = await DevineAudioController.registered();
      final paths = await controller.paths(widget.item);
      if (paths == null) throw StateError('Excerpt not cached');
      lease ??= await locator<AudioCoordinator>().requestQuizAudio();
      await locator<QuizRecitationPlayer>().playFiles(paths);
      if (mounted) {
        setState(() => audioReady = true);
        _notifyReady(true);
      }
    } catch (_) {
      if (mounted) setState(() => offerReading = true);
    }
  }

  @override
  void dispose() {
    unawaited(lease?.release());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    if (needsAudio && !showArabic) {
      if (offerReading) {
        return Column(
          children: [
            Text(
              widget.texts.of(QuizTextKeys.audioErreurTexte),
              style: QuizTextStyles.poppins(size: 14, color: c.inkSecondary),
            ),
            QuizTextButton(
              label: widget.texts.of(QuizTextKeys.audioErreurLire),
              onPressed: () {
                setState(() => showArabic = true);
                _notifyReady(true);
              },
            ),
          ],
        );
      }
      return Column(
        children: [
          Icon(Icons.graphic_eq_rounded, color: c.green, size: 52),
          const SizedBox(height: 8),
          QuizPrimaryButton(
            label: widget.texts.of(
              audioReady
                  ? QuizTextKeys.devineRejouer
                  : QuizTextKeys.devineJouer,
            ),
            icon: Icons.play_arrow_rounded,
            onPressed: audioReady ? () => unawaited(_play()) : null,
          ),
        ],
      );
    }
    final item = widget.item;
    if (item.game == 'devine' && !item.context.containsKey('revision_lead')) {
      return QuizVerseBox(
        label: widget.texts.of(QuizTextKeys.memorisationVersetAffiche),
        surah: item.link.surah,
        startAyah: item.link.ayah,
        endAyah: item.link.ayahEnd,
      );
    }
    final lead = item.context.containsKey('revision_lead')
        ? item.context['revision_lead'] ?? ''
        : [
            for (var ayah = item.link.ayah; ayah <= item.link.ayahEnd; ayah++)
              quran.getVerse(item.link.surah, ayah),
          ].join(' ');
    final arabic =
        item.game == 'devine' || item.context['lead_is_arabic'] == 'true';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: quizCardDecoration(c),
      child: Text(
        lead,
        textDirection: arabic ? TextDirection.rtl : TextDirection.ltr,
        textAlign: arabic ? TextAlign.right : TextAlign.left,
        style: arabic
            ? QuizTextStyles.arabic(size: 24, color: c.ink)
            : QuizTextStyles.poppins(size: 16, color: c.ink),
      ),
    );
  }
}
