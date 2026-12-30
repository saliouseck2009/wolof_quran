import 'package:flutter/material.dart';

import 'surah_mini_player_overlay.dart';

class GlobalMiniPlayerShell extends StatelessWidget {
  final Widget child;

  /// What the page shows next to the player.
  final Widget? beside;

  const GlobalMiniPlayerShell({super.key, required this.child, this.beside});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(child: child),
        Material(
          type: MaterialType.transparency,
          child: SurahMiniPlayerOverlay(beside: beside),
        ),
      ],
    );
  }
}
