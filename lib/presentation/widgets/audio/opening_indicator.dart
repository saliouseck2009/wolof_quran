import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../cubits/surah_mini_player_cubit.dart';

/// Turns instead of [child] between the touch and the first sound of a surah.
class OpeningIndicator extends StatelessWidget {
  const OpeningIndicator({
    super.key,
    required this.reciterId,
    required this.surahNumber,
    required this.size,
    required this.child,
    this.color,
  });

  final String reciterId;
  final int surahNumber;
  final double size;
  final Widget child;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final player = context.read<SurahMiniPlayerCubit?>();
    if (player == null) return child;
    return ValueListenableBuilder<(String, int)?>(
      valueListenable: player.opening,
      builder: (context, opening, _) => opening != (reciterId, surahNumber)
          ? child
          : Center(
              widthFactor: 1,
              heightFactor: 1,
              child: SizedBox.square(
                dimension: size,
                child: Padding(
                  padding: const EdgeInsets.all(2),
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: color,
                  ),
                ),
              ),
            ),
    );
  }
}
