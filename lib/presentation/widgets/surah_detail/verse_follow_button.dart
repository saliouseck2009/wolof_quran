import 'package:flutter/material.dart';

import '../../../l10n/generated/app_localizations.dart';
import '../audio/player_parts.dart';
import 'verse_follow.dart';

/// Next to the player while the surah of the page is heard: stops following
/// the verses, or follows them again. A small disc, to hide as little of the
/// text as possible; it turns to gold when it is off, for someone who scrolled
/// away to find it.
class VerseFollowButton extends StatelessWidget {
  const VerseFollowButton({super.key, required this.follow});

  final VerseFollow follow;

  /// As high as the pill of the player: the finger has more room than the eye.
  static const double _touch = 48;
  static const double _disc = 40;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: follow,
    builder: (context, _) {
      if (follow.heard == null) return const SizedBox.shrink();
      final localizations = AppLocalizations.of(context)!;
      final colors = PlayerColors.of(context);
      final isOn = follow.isOn;
      final label = isOn
          ? localizations.stopFollowingVerses
          : localizations.followVerses;
      final onTap = isOn ? follow.stop : follow.start;
      return Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          onTap: onTap,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: SizedBox.square(
              dimension: _touch,
              child: Center(
                child: Material(
                  color: isOn ? colors.background : colors.gold,
                  shape: const CircleBorder(),
                  elevation: 6,
                  shadowColor: Colors.black54,
                  child: SizedBox.square(
                    dimension: _disc,
                    child: Icon(
                      isOn
                          ? Icons.gps_fixed_rounded
                          : Icons.gps_not_fixed_rounded,
                      size: 20,
                      color: isOn ? colors.gold : colors.background,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
}
