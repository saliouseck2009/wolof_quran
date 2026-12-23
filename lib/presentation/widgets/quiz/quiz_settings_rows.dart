import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import 'quiz_text_styles.dart';

/// Rows of FunReglages and FunAudioStockage: a titled group, a switch
/// row and a row that opens something.
class QuizSettingsGroup extends StatelessWidget {
  final String title;
  final List<Widget> rows;

  const QuizSettingsGroup({super.key, required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              title,
              style: QuizTextStyles.poppins(
                size: 12,
                weight: FontWeight.w700,
                letterSpacing: 0.9,
                color: c.onGold,
              ),
            ),
          ),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: c.border),
                  rows[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class QuizSettingsRowText extends StatelessWidget {
  final String title;
  final String? subtitle;

  const QuizSettingsRowText({super.key, required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: QuizTextStyles.poppins(
            size: 15,
            weight: FontWeight.w600,
            color: c.ink,
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: QuizTextStyles.poppins(
              size: 12.5,
              height: 1.35,
              color: c.inkMuted,
            ),
          ),
      ],
    );
  }
}

class QuizSwitchRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const QuizSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return MergeSemantics(
      child: InkWell(
        onTap: () => onChanged(!value),
        excludeFromSemantics: true,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: QuizSettingsRowText(title: title, subtitle: subtitle),
              ),
              const SizedBox(width: 12),
              Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: c.onFill,
                activeTrackColor: c.greenFill,
                inactiveThumbColor: c.inkMuted,
                inactiveTrackColor: c.track,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class QuizActionRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? action;
  final Color? actionColor;
  final VoidCallback? onTap;

  const QuizActionRow({
    super.key,
    required this.title,
    required this.subtitle,
    this.action,
    this.actionColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: LayoutBuilder(
            builder: (context, constraints) => Row(
              children: [
                Expanded(
                  child: QuizSettingsRowText(title: title, subtitle: subtitle),
                ),
                if (action != null) ...[
                  const SizedBox(width: 12),
                  // A long action (« 3,7 / 9,2 Mo ») wraps with a large font
                  // instead of pushing the row out of the screen.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxWidth: constraints.maxWidth * 0.4,
                    ),
                    child: Text(
                      action!,
                      textAlign: TextAlign.end,
                      style: QuizTextStyles.poppins(
                        size: 14,
                        weight: FontWeight.w700,
                        color: actionColor ?? c.green,
                      ),
                    ),
                  ),
                ],
                if (onTap != null)
                  Icon(Icons.chevron_right_rounded, color: c.inkSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
