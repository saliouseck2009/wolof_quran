import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_audio_storage.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_sheet.dart';
import '../../widgets/quiz/quiz_text_styles.dart';

/// « 9,4 Mo »: decimal megabytes, one decimal, French comma.
String quizMegabytes(QuizTexts texts, int bytes) =>
    texts.of(QuizTextKeys.audioMo, {'n': quizMegabyteNumber(bytes)});

String quizMegabyteNumber(int bytes) =>
    (bytes / 1000000).toStringAsFixed(1).replaceAll('.', ',');

enum QuizJuzChoice { download, play }

/// FunAudioJuz: the recitation of a juz, its size said before anything is
/// downloaded. [atStart]: offered before a game, which can start without.
Future<QuizJuzChoice?> showQuizJuzSheet(
  BuildContext context, {
  required QuizAudioLot lot,
  required QuizAudioStorageState storage,
  required bool wifiOnly,
  required QuizTexts texts,
  bool atStart = false,
}) => showQuizSheet<QuizJuzChoice>(
  context: context,
  builder: (_) => _JuzSheet(
    lot: lot,
    storage: storage,
    wifiOnly: wifiOnly,
    texts: texts,
    atStart: atStart,
  ),
);

class _JuzSheet extends StatelessWidget {
  const _JuzSheet({
    required this.lot,
    required this.storage,
    required this.wifiOnly,
    required this.texts,
    required this.atStart,
  });

  final QuizAudioLot lot;
  final QuizAudioStorageState storage;
  final bool wifiOnly;
  final QuizTexts texts;
  final bool atStart;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final n = {'n': lot.juz!};
    final left = lot.totalBytes - lot.cachedBytes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          texts.of(
            // Not for the few verses another game brought.
            lot.requested && lot.cachedVerses > 0
                ? QuizTextKeys.audioJuzTitrePartiel
                : QuizTextKeys.audioJuzTitre,
            n,
          ),
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(
            size: 21,
            weight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          texts.of(
            atStart
                ? QuizTextKeys.audioJuzTexteJeu
                : QuizTextKeys.audioJuzTexte,
          ),
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(
            size: 14,
            height: 1.5,
            color: c.inkSecondary,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.greenLight,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                texts.of(QuizTextKeys.audioJuzDetail, {
                  'taille': quizMegabytes(texts, left),
                  'n': lot.verseCount - lot.cachedVerses,
                  'recitateur': texts.of(QuizTextKeys.reglagesRecitateurDefaut),
                }),
                style: QuizTextStyles.poppins(
                  size: 14,
                  weight: FontWeight.w700,
                  color: c.greenDark,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                storage.wifi
                    ? texts.of(QuizTextKeys.audioJuzWifi, {
                        'n': lot.downloadMinutes,
                      })
                    : wifiOnly
                    ? texts.of(QuizTextKeys.audioJuzAttente)
                    : texts.of(QuizTextKeys.audioJuzMobile, {
                        'taille': quizMegabytes(texts, left),
                      }),
                style: QuizTextStyles.poppins(size: 13, color: c.inkBody),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        QuizPrimaryButton(
          key: const ValueKey('juz-download'),
          label: texts.of(QuizTextKeys.audioJuzTelecharger, n),
          onPressed: () => Navigator.of(context).pop(QuizJuzChoice.download),
        ),
        QuizTextButton(
          key: const ValueKey('juz-later'),
          label: texts.of(
            atStart
                ? QuizTextKeys.audioJuzJouer
                : QuizTextKeys.audioJuzPlusTard,
          ),
          onPressed: () =>
              Navigator.of(context).pop(atStart ? QuizJuzChoice.play : null),
        ),
      ],
    );
  }
}
