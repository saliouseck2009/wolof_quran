import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../widgets/quiz/quiz_emblem.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_sheet.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'quiz_day_format.dart';

/// The first series is playable as soon as its excerpts are cached.
class QuizAudioPrepPage extends StatelessWidget {
  final QuizTexts texts;
  final int excerptCount;
  final int downloadedBytes;
  final int totalBytes;
  final bool isWifi;
  final bool ready;
  final VoidCallback onStart;
  final VoidCallback onRead;

  const QuizAudioPrepPage({
    super.key,
    required this.texts,
    required this.excerptCount,
    required this.downloadedBytes,
    required this.totalBytes,
    required this.isWifi,
    required this.ready,
    required this.onStart,
    required this.onRead,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final progress = totalBytes <= 0
        ? 0.0
        : (downloadedBytes / totalBytes).clamp(0.0, 1.0);
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: ListView(
          padding: QuizLayout.padding(
            context,
            const EdgeInsets.fromLTRB(24, 12, 24, 24),
          ),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(Icons.chevron_left_rounded, color: c.ink),
              ),
            ),
            const SizedBox(height: 24),
            const Center(
              child: QuizEmblem(icon: Icons.headphones_rounded, size: 92),
            ),
            const SizedBox(height: 20),
            Text(
              texts.of(QuizTextKeys.audioPrepTitre),
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(
                size: 25,
                weight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              texts.of(QuizTextKeys.audioPrepSousTitre, {'n': excerptCount}),
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 15, color: c.inkSecondary),
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: quizCardDecoration(c),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    texts.of(QuizTextKeys.audioPrepPartie, {'n': excerptCount}),
                    style: QuizTextStyles.poppins(
                      size: 16,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Semantics(
                    label: texts.of(QuizTextKeys.audioPrepTaille, {
                      'fait': quizMegabyteNumber(
                        downloadedBytes,
                        texts.language,
                      ),
                      'total': quizMegabyteNumber(totalBytes, texts.language),
                    }),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 12,
                      borderRadius: BorderRadius.circular(8),
                      backgroundColor: c.track,
                      color: c.green,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    texts.of(QuizTextKeys.audioPrepTaille, {
                      'fait': quizMegabyteNumber(
                        downloadedBytes,
                        texts.language,
                      ),
                      'total': quizMegabyteNumber(totalBytes, texts.language),
                    }),
                    textAlign: TextAlign.end,
                    style: QuizTextStyles.poppins(size: 13, color: c.inkMuted),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text(
              texts.of(
                isWifi
                    ? QuizTextKeys.audioPrepWifi
                    : QuizTextKeys.audioPrepMobile,
              ),
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 13, color: c.green),
            ),
            const SizedBox(height: 12),
            Text(
              texts.of(QuizTextKeys.audioPrepReste),
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 13, color: c.inkSecondary),
            ),
            const SizedBox(height: 8),
            Text(
              texts.of(QuizTextKeys.audioPrepRecitation, {
                'recitateur': texts.of(QuizTextKeys.reglagesRecitateurDefaut),
              }),
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 13, color: c.inkSecondary),
            ),
            const SizedBox(height: 26),
            QuizPrimaryButton(
              label: texts.of(
                ready
                    ? QuizTextKeys.audioPrepCommencer
                    : QuizTextKeys.audioPrepAttente,
              ),
              onPressed: ready ? onStart : null,
            ),
            const SizedBox(height: 8),
            QuizTextButton(
              label: texts.of(QuizTextKeys.audioPrepLire),
              onPressed: onRead,
            ),
            const SizedBox(height: 8),
            Text(
              texts.of(QuizTextKeys.audioPrepQuitter),
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 12, color: c.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}

/// Returns true only when the player explicitly chooses reading mode.
Future<bool> showContinueReadingOffer(
  BuildContext context,
  QuizTexts texts,
) async {
  final result = await showQuizSheet<bool>(
    context: context,
    builder: (sheetContext) {
      final c = QuizColors.of(sheetContext);
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            texts.of(QuizTextKeys.audioContinuerLectureTitre),
            style: QuizTextStyles.poppins(
              size: 22,
              weight: FontWeight.w700,
              color: c.ink,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            texts.of(QuizTextKeys.audioContinuerLectureTexte),
            style: QuizTextStyles.poppins(size: 15, color: c.inkSecondary),
          ),
          const SizedBox(height: 20),
          QuizPrimaryButton(
            label: texts.of(QuizTextKeys.audioContinuerLectureBouton),
            onPressed: () => Navigator.of(sheetContext).pop(true),
          ),
          QuizTextButton(
            label: texts.of(QuizTextKeys.audioContinuerLectureAttendre),
            onPressed: () => Navigator.of(sheetContext).pop(false),
          ),
        ],
      );
    },
  );
  return result ?? false;
}

enum QuizAudioFailureChoice { retry, read }

/// A failed question remains unanswered until the excerpt can be heard or read.
Future<QuizAudioFailureChoice?> showQuizAudioFailure(
  BuildContext context,
  QuizTexts texts,
) => showQuizSheet<QuizAudioFailureChoice>(
  context: context,
  builder: (sheetContext) {
    final c = QuizColors.of(sheetContext);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          texts.of(QuizTextKeys.audioErreurTitre),
          style: QuizTextStyles.poppins(
            size: 22,
            weight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          texts.of(QuizTextKeys.audioErreurTexte),
          style: QuizTextStyles.poppins(size: 15, color: c.inkSecondary),
        ),
        const SizedBox(height: 20),
        QuizPrimaryButton(
          label: texts.of(QuizTextKeys.audioErreurReessayer),
          onPressed: () =>
              Navigator.of(sheetContext).pop(QuizAudioFailureChoice.retry),
        ),
        QuizTextButton(
          label: texts.of(QuizTextKeys.audioErreurLire),
          onPressed: () =>
              Navigator.of(sheetContext).pop(QuizAudioFailureChoice.read),
        ),
      ],
    );
  },
);
