import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../../core/layout/breakpoints.dart';

/// The quiz pages on wide windows: the layout of a phone, centred and no
/// wider than it stays easy to read, while the backgrounds keep the whole
/// width. Nothing changes on a phone held upright.
abstract final class QuizLayout {
  /// Questions, reports, settings.
  static const double column = ContentWidths.form;

  /// Lists of cards and grids.
  static const double cards = ContentWidths.reading;

  /// The question and its answers next to each other.
  static const double sideBySide = ContentWidths.page;

  /// The margin of the quiz pages on a phone.
  static const double _margin = 20;

  /// Below this height, a phone held sideways, the question goes next to
  /// its answers instead of above them.
  static const double _shortWindow = 500;

  static bool isSideways(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return size.height < _shortWindow && size.width >= Breakpoints.medium;
  }

  /// The width of a question: its two blocks side by side need more room.
  static double question(BuildContext context) =>
      isSideways(context) ? sideBySide : column;

  /// How many tiles at least [tile] wide fit next to each other in a page
  /// of [maxWidth], with [gap] between them.
  static int columns(
    BuildContext context, {
    required double tile,
    required int atLeast,
    required int atMost,
    double maxWidth = cards,
    double gap = 12,
  }) {
    final width = math.min(
      MediaQuery.sizeOf(context).width,
      pageWidth(maxWidth),
    );
    final fitting = (width - 2 * _margin + gap) / (tile + gap);
    return fitting.floor().clamp(atLeast, atMost);
  }

  /// The widest a page of [maxWidth] of content gets, margins included.
  static double pageWidth(double maxWidth) => maxWidth + 2 * _margin;

  /// [padding] of a scroll view as wide as the window, its sides grown so
  /// that the content is centred. The whole width still scrolls.
  ///
  /// [safeSides] also keeps clear of the notch of a phone held sideways,
  /// for a page with no [SafeArea] around it.
  static EdgeInsets padding(
    BuildContext context,
    EdgeInsets padding, {
    double maxWidth = column,
    bool safeSides = false,
  }) {
    final insets = MediaQuery.paddingOf(context);
    final width = MediaQuery.sizeOf(context).width - insets.horizontal;
    final centring = math.max(0.0, (width - pageWidth(maxWidth)) / 2);
    return padding.copyWith(
      left: padding.left + centring + (safeSides ? insets.left : 0),
      right: padding.right + centring + (safeSides ? insets.right : 0),
    );
  }
}

/// A [Padding] for a block of a quiz page: on a wide window, the block is
/// centred and capped (see [QuizLayout]). Under a widget that measures its
/// child ([IntrinsicHeight], [SliverFillRemaining]), use a [Padding] with
/// [QuizLayout.padding] instead: the cap does not count in the measure.
class QuizColumn extends StatelessWidget {
  final EdgeInsets padding;
  final double maxWidth;
  final Widget child;

  const QuizColumn({
    super.key,
    this.padding = EdgeInsets.zero,
    this.maxWidth = QuizLayout.column,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: QuizLayout.pageWidth(maxWidth)),
          child: SizedBox(
            width: double.infinity,
            child: Padding(padding: padding, child: child),
          ),
        ),
      ),
    );
  }
}

/// Cards under each other on a phone, two per row of the same height when
/// the window is wide enough.
class QuizCardGrid extends StatelessWidget {
  static const double gap = 14;

  final List<Widget> children;

  const QuizCardGrid({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final columns = QuizLayout.columns(
      context,
      tile: 270,
      atLeast: 1,
      atMost: 2,
      gap: gap,
    );
    if (columns == 1) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: gap,
        children: children,
      );
    }
    return Column(
      spacing: gap,
      children: [
        for (var i = 0; i < children.length; i += columns)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: gap,
              children: [
                for (var j = i; j < i + columns; j++)
                  Expanded(
                    child: j < children.length
                        ? children[j]
                        : const SizedBox.shrink(),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
