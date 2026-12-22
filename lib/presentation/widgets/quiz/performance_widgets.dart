import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_text_styles.dart';

/// Colours of the days in Mes performances (FunPerfCal).
abstract final class PracticeColors {
  static const both = Color(0xFF00695F);
  static const reading = Color(0xFF7FB8AC);
  static const quiz = Color(0xFFE8B83A);
  static const none = Color(0xFFEDE9DC);
}

/// A page of Mes performances: the green header with its title, then the
/// content on cream.
class PerformanceScaffold extends StatelessWidget {
  final String title;

  /// Under the title, still on green.
  final Widget? header;
  final List<Widget> children;

  const PerformanceScaffold({
    super.key,
    required this.title,
    required this.children,
    this.header,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: c.background,
        body: Column(
          children: [
            // Stays green under the status bar while the page scrolls.
            Container(height: top, color: c.greenDark),
            Expanded(
              child: MediaQuery.removePadding(
                context: context,
                removeTop: true,
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [c.greenDark, c.green],
                        ),
                      ),
                      child: SafeArea(
                        top: false,
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 16, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: () =>
                                        Navigator.of(context).maybePop(),
                                    icon: Icon(
                                      Icons.chevron_left_rounded,
                                      color: c.surface,
                                      size: 28,
                                    ),
                                    tooltip: MaterialLocalizations.of(
                                      context,
                                    ).backButtonTooltip,
                                  ),
                                  Expanded(
                                    child: Semantics(
                                      container: true,
                                      header: true,
                                      child: Text(
                                        title,
                                        style: QuizTextStyles.poppins(
                                          size: 20,
                                          weight: FontWeight.w700,
                                          color: c.surface,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              ?header,
                            ],
                          ),
                        ),
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: children,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A white card.
class PerformanceCard extends StatelessWidget {
  final Widget child;
  final Color? color;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  const PerformanceCard({
    super.key,
    required this.child,
    this.color,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? QuizColors.of(context).surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: child,
    );
    if (onTap == null) return card;
    return MergeSemantics(
      child: Semantics(
        button: true,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: card,
        ),
      ),
    );
  }
}

/// « Ta semaine », « Explorer », « Badges », and what stands at its end.
class PerformanceSectionTitle extends StatelessWidget {
  final String title;
  final Widget? trailing;

  const PerformanceSectionTitle({
    super.key,
    required this.title,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    spacing: 12,
    children: [
      Semantics(
        header: true,
        child: Text(
          title,
          style: QuizTextStyles.poppins(
            size: 18,
            weight: FontWeight.w700,
            color: QuizColors.of(context).ink,
          ),
        ),
      ),
      ?trailing,
    ],
  );
}

/// Two cards side by side, one under the other when the text is large.
class PerformancePair extends StatelessWidget {
  final List<Widget> children;

  const PerformancePair({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(10) > 14) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: children,
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          for (final child in children) Expanded(child: child),
          if (children.length == 1) const Expanded(child: SizedBox()),
        ],
      ),
    );
  }
}
