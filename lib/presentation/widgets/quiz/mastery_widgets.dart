import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/quiz_motion.dart';
import 'medal_coin.dart';
import 'quiz_buttons.dart';
import 'quiz_card.dart';
import 'quiz_layout.dart';
import 'quiz_result_banner.dart';
import 'quiz_stage.dart';
import 'quiz_text_styles.dart';

// What the pages that lead to mastery share: the verses of a surah and the
// numbers of the 114.

/// What is confirmed, over what is learned, in a pale gold.
class MasteryBar extends StatelessWidget {
  const MasteryBar({
    super.key,
    required this.learned,
    required this.confirmed,
    required this.track,
  });

  final double learned;
  final double confirmed;
  final Color track;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    Widget bar(double value, Color color, Color background) =>
        LinearProgressIndicator(
          value: value,
          minHeight: 10,
          color: color,
          backgroundColor: background,
        );
    // The texts under it say the same thing.
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: Stack(
          children: [
            bar(learned, c.gold.withValues(alpha: 0.45), track),
            bar(confirmed, c.gold, Colors.transparent),
          ],
        ),
      ),
    );
  }
}

/// A [MasteryBar] that fills when it appears, then slides to each new value.
class MasteryFillingBar extends StatelessWidget {
  const MasteryFillingBar({
    super.key,
    required this.learned,
    required this.confirmed,
    required this.track,
  });

  final double learned;
  final double confirmed;
  final Color track;

  @override
  Widget build(BuildContext context) => QuizFilling(
    value: learned,
    builder: (_, learned) => QuizFilling(
      value: confirmed,
      builder: (_, confirmed) =>
          MasteryBar(learned: learned, confirmed: confirmed, track: track),
    ),
  );
}

/// What is learned so far in an exercise, instead of its turns: they grow
/// with each mistake, and would never seem to end.
class MasteryGameProgress extends StatelessWidget {
  const MasteryGameProgress({
    super.key,
    required this.learned,
    required this.total,
    required this.text,
  });

  final int learned;
  final int total;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TweenAnimationBuilder(
          tween: Tween(end: learned / total),
          duration: QuizMotion.reduced(context)
              ? Duration.zero
              : QuizMotion.turn,
          curve: QuizMotion.enter,
          builder: (_, value, _) =>
              MasteryBar(learned: value, confirmed: value, track: c.track),
        ),
        const SizedBox(height: 4),
        Text(
          text,
          style: QuizTextStyles.poppins(
            size: 12.5,
            weight: FontWeight.w600,
            color: c.inkSecondary,
          ),
        ),
      ],
    );
  }
}

/// The rule, or what waits today.
class MasteryNote extends StatelessWidget {
  const MasteryNote({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String? title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: quizCardDecoration(c),
      child: Row(
        children: [
          Icon(icon, color: c.goldStroke, size: 30),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (title case final title?)
                  Text(
                    title,
                    style: QuizTextStyles.poppins(
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                Text(
                  text,
                  style: QuizTextStyles.poppins(
                    size: 14,
                    color: c.inkBody,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// After an answer: what it changed, then the right answer and the one
/// chosen by mistake.
class MasteryAnswer extends StatelessWidget {
  const MasteryAnswer({
    super.key,
    required this.right,
    required this.title,
    required this.text,
    required this.cards,
    required this.report,
    required this.continueLabel,
    required this.onContinue,
  });

  final bool right;
  final String title;
  final String text;
  final List<Widget> cards;

  /// « Signaler une erreur ».
  final Widget report;
  final String continueLabel;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Expanded(
        child: ListView(
          padding: QuizLayout.padding(
            context,
            const EdgeInsets.fromLTRB(20, 4, 20, 8),
          ),
          children: [
            QuizResultBanner(right: right, title: title, text: text),
            for (final card in cards)
              Padding(padding: const EdgeInsets.only(top: 12), child: card),
            const SizedBox(height: 8),
            report,
          ],
        ),
      ),
      QuizColumn(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          16 + MediaQuery.paddingOf(context).bottom,
        ),
        child: SizedBox(
          width: double.infinity,
          child: QuizPrimaryButton(
            key: const ValueKey('mastery-continue'),
            label: continueLabel,
            onPressed: onContinue,
          ),
        ),
      ),
    ],
  );
}

/// The end of a game of the path.
class MasteryReport extends StatelessWidget {
  const MasteryReport({
    super.key,
    required this.success,
    this.celebrates = false,
    required this.title,
    required this.text,
    required this.details,
    required this.goOn,
    required this.backLabel,
  });

  /// Nothing was missed.
  final bool success;

  /// Surahs just joined the collection: confetti fall.
  final bool celebrates;
  final String title;
  final String text;
  final List<Widget> details;

  /// What comes next, when something waits.
  final (String label, VoidCallback onPressed)? goOn;
  final String backLabel;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return QuizStage.result(
      celebrates: celebrates,
      child: Scaffold(
        backgroundColor: c.background,
        body: QuizConfetti(
          resting: const [],
          falls: celebrates,
          child: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: QuizLayout.padding(
                      context,
                      const EdgeInsets.fromLTRB(24, 36, 24, 12),
                    ),
                    children: [
                      Center(
                        child: QuizStep.pop(
                          order: 0,
                          child: CircleAvatar(
                            radius: 44,
                            backgroundColor: success ? c.success : c.gold,
                            child: Icon(
                              success
                                  ? Icons.check_rounded
                                  : Icons.refresh_rounded,
                              size: 52,
                              color: success ? c.onFill : c.goldInk,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      QuizStep(
                        order: 2,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: QuizTextStyles.poppins(
                            size: 26,
                            weight: FontWeight.w800,
                            color: c.ink,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      QuizStep(
                        order: 3,
                        child: Text(
                          text,
                          textAlign: TextAlign.center,
                          style: QuizTextStyles.poppins(
                            size: 15,
                            color: c.inkBody,
                            height: 1.45,
                          ),
                        ),
                      ),
                      // Some show the translation of a verse.
                      for (final (i, detail) in details.indexed)
                        QuizStep.still(order: 4 + i, child: detail),
                    ],
                  ),
                ),
                QuizColumn(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (goOn case (final label, final onPressed)) ...[
                        QuizPrimaryButton(
                          key: const ValueKey('mastery-go-on'),
                          label: label,
                          onPressed: onPressed,
                        ),
                        const SizedBox(height: 6),
                        QuizTextButton(
                          key: const ValueKey('mastery-back'),
                          label: backLabel,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                      ] else
                        QuizPrimaryButton(
                          key: const ValueKey('mastery-back'),
                          label: backLabel,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                    ],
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

/// The bar and its text in a report.
class MasteryReportBar extends StatelessWidget {
  const MasteryReportBar({
    super.key,
    required this.learned,
    required this.confirmed,
    required this.text,
  });

  final double learned;
  final double confirmed;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MasteryFillingBar(
            learned: learned,
            confirmed: confirmed,
            track: c.track,
          ),
          const SizedBox(height: 8),
          Text(
            text,
            textAlign: TextAlign.center,
            style: QuizTextStyles.poppins(
              size: 14,
              weight: FontWeight.w600,
              color: c.inkSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// What a report calls what was missed.
class MasteryReportTitle extends StatelessWidget {
  const MasteryReportTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 22),
    child: Text(
      text,
      style: QuizTextStyles.poppins(
        size: 15,
        weight: FontWeight.w700,
        color: QuizColors.of(context).ink,
      ),
    ),
  );
}

/// Everything was answered since the button was drawn: back to the page
/// that knows it.
class NothingToAsk extends StatefulWidget {
  const NothingToAsk({super.key});

  @override
  State<NothingToAsk> createState() => _NothingToAskState();
}

class _NothingToAskState extends State<NothingToAsk> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).maybePop();
    });
  }

  @override
  Widget build(BuildContext context) =>
      Scaffold(backgroundColor: QuizColors.of(context).background);
}
