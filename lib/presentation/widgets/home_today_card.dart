import 'package:flutter/material.dart';

import '../utils/home_card_colors.dart';

/// A line of the "Today" part of the home: an icon, a title with a small
/// text above or under it, and a chevron. The whole card opens it.
class HomeTodayCard extends StatelessWidget {
  final IconData icon;
  final BorderRadius iconRadius;
  final Color iconBackground;
  final Color background;

  /// Small gold text above the title.
  final String? overline;
  final String title;

  /// Small muted text under the title.
  final String? subtitle;
  final VoidCallback onTap;

  const HomeTodayCard({
    super.key,
    required this.icon,
    required this.iconRadius,
    required this.iconBackground,
    required this.background,
    required this.title,
    required this.onTap,
    this.overline,
    this.subtitle,
  });

  static const double iconBoxSize = 42;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final goldInk = homeGoldInk(colorScheme);
    final overline = this.overline;
    final subtitle = this.subtitle;

    return Semantics(
      button: true,
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: iconBoxSize,
                  height: iconBoxSize,
                  decoration: BoxDecoration(
                    color: iconBackground,
                    borderRadius: iconRadius,
                  ),
                  child: Icon(icon, size: 20, color: goldInk),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (overline != null) ...[
                        Text(
                          overline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            height: 1.35,
                            fontWeight: FontWeight.w600,
                            color: goldInk,
                          ),
                        ),
                        const SizedBox(height: 2),
                      ],
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins',
                          fontSize: overline != null ? 14 : 15,
                          height: 1.32,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      if (subtitle != null)
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Poppins',
                            fontSize: 12,
                            height: 1.35,
                            color: homeMutedInk(colorScheme),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 22,
                  color: homeMutedInk(colorScheme),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
