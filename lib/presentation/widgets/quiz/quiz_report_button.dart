import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/contact.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../core/services/app_info_service.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../snackbar.dart';
import 'quiz_text_styles.dart';

/// « Signaler une erreur », discreet, under an answer: opens an e-mail
/// already filled with what is needed to find the question. Nothing leaves
/// the phone until the player sends it.
class QuizReportButton extends StatelessWidget {
  const QuizReportButton({
    super.key,
    required this.item,
    required this.contentVersion,
    required this.texts,
    this.color,
  });

  final QuizItem item;

  /// Version of the content the question was drawn from.
  final String contentVersion;
  final QuizTexts texts;

  /// Of the text; the secondary ink by default.
  final Color? color;

  String get _subject =>
      texts.of(QuizTextKeys.signalerObjet, {'id': item.questionId});

  String _body(String appVersion) => texts.of(QuizTextKeys.signalerCorps, {
    'id': item.questionId,
    'question': item.question,
    'reponse': item.correctChoice.text,
    'reference': '${item.link.surah}:${item.link.ayah}',
    'contenu': contentVersion,
    'version': appVersion,
  });

  Future<void> _report(BuildContext context) async {
    final body = _body(await AppInfoService.getAppVersionLabel());
    var opened = false;
    try {
      opened = await launchUrl(reportUri(subject: _subject, body: body));
    } on PlatformException {
      // No application for the e-mails.
    }
    if (opened) return;
    await Clipboard.setData(ClipboardData(text: '$_subject\n\n$body'));
    if (!context.mounted) return;
    CustomSnackbar.showSnackbar(
      context,
      texts.of(QuizTextKeys.signalerCopie, {'email': contactEmail}),
      duration: 6,
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? QuizColors.of(context).inkSecondary;
    return Center(
      child: TextButton.icon(
        key: const ValueKey('quiz-report'),
        style: TextButton.styleFrom(
          foregroundColor: color,
          minimumSize: const Size(48, 48),
        ),
        onPressed: () => _report(context),
        icon: const Icon(Icons.outlined_flag_rounded, size: 18),
        label: Text(
          texts.of(QuizTextKeys.signalerBouton),
          style: QuizTextStyles.poppins(
            size: 13,
            weight: FontWeight.w600,
            color: color,
          ),
        ),
      ),
    );
  }
}

/// The e-mail of a report. `Uri.queryParameters` would write the spaces as
/// « + », which the mail applications show as they are.
Uri reportUri({required String subject, required String body}) => Uri(
  scheme: 'mailto',
  path: contactEmail,
  query:
      'subject=${Uri.encodeComponent(subject)}'
      '&body=${Uri.encodeComponent(body)}',
);
