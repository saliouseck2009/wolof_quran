import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/config/theme/readable_inks.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../utils/verse_video_selection.dart';
import 'share_format.dart';

/// Picks the verses to share: the cards of the surah side by side, with a
/// frame around those chosen. A touch adds or removes, the two handles of the
/// frame move its ends, and the bar below compares the video to its limits.
class VerseRangePicker extends StatefulWidget {
  const VerseRangePicker({
    super.key,
    required this.surahName,
    required this.verseCount,
    required this.first,
    required this.last,
    required this.maxVerses,
    required this.cardBuilder,
    required this.durationOf,
    required this.onVerseShown,
    required this.isDurationUnknown,
    required this.onChanged,
    required this.onDone,
  });

  final String surahName;
  final int verseCount;
  final int first;
  final int last;
  final int maxVerses;

  /// The small card of a verse, laid out at [cardSize].
  final Widget Function(int verse) cardBuilder;
  final Duration? Function(int verse) durationOf;

  /// A card came on screen: its duration may be looked for.
  final ValueChanged<int> onVerseShown;

  /// Whether the length of the video will stay unknown for now, its audio not
  /// being on the phone.
  final bool isDurationUnknown;

  /// [verse] is the one to show: added, or left at the end that lost one.
  final void Function(int first, int last, int verse) onChanged;
  final VoidCallback onDone;

  static const Size cardSize = Size(138, 246);

  @override
  State<VerseRangePicker> createState() => _VerseRangePickerState();
}

class _VerseRangePickerState extends State<VerseRangePicker> {
  /// Around the first card. Its handle stays out of the edge of the screen,
  /// where Android takes a pull for its « back » gesture.
  static const double _margin = 40;
  static const double _frame = 6;
  static const double _gap = 12;

  final _strip = GlobalKey();
  ScrollController? _controller;
  double _cardWidth = VerseRangePicker.cardSize.width;

  double get _pitch => _cardWidth + _gap;

  // The handle being pulled, and where the finger is in the strip.
  bool? _pullsFirst;
  double _pullX = 0;
  Timer? _autoScroll;

  @override
  void dispose() {
    _autoScroll?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  void _tap(int verse) {
    final VerseRangePicker(:first, :last, :maxVerses) = widget;
    if (first == last && verse == first) return;
    if (verse == first) {
      widget.onChanged(first + 1, last, first + 1);
    } else if (verse == last) {
      widget.onChanged(first, last - 1, last - 1);
    } else if (verse > first && verse < last) {
      // Already in: only the one of the image changes.
      widget.onChanged(first, last, verse);
    } else {
      final newFirst = math.min(first, verse);
      final newLast = math.max(last, verse);
      if (newLast - newFirst < maxVerses) {
        widget.onChanged(newFirst, newLast, verse);
      } else {
        // Too far for one video: start again from there.
        widget.onChanged(verse, verse, verse);
      }
      _reveal(verse);
    }
    HapticFeedback.selectionClick();
  }

  /// Scrolls until [verse] and a piece of its neighbours are on screen.
  void _reveal(int verse) {
    final controller = _controller;
    if (controller == null || !controller.hasClients) return;
    final position = controller.position;
    final start = (verse - 1.4) * _pitch;
    final end = (verse + 0.4) * _pitch + _margin - position.viewportDimension;
    final target = position.pixels > start
        ? start
        : (position.pixels < end ? end : position.pixels);
    controller.animateTo(
      target.clamp(position.minScrollExtent, position.maxScrollExtent),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
  }

  void _pull(bool isFirst, Offset globalPosition) {
    final box = _strip.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;
    final x = box.globalToLocal(globalPosition).dx;
    _pullsFirst = isFirst;
    _pullX = Directionality.of(context) == TextDirection.rtl
        ? box.size.width - x
        : x;
    _applyPull();

    // Near an edge, the cards come by themselves.
    const edge = 36.0;
    final step = _pullX < edge
        ? -7.0
        : (_pullX > box.size.width - edge ? 7.0 : 0.0);
    _autoScroll?.cancel();
    if (step == 0) return;
    _autoScroll = Timer.periodic(const Duration(milliseconds: 16), (_) {
      final position = _controller!.position;
      _controller!.jumpTo(
        (position.pixels + step).clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        ),
      );
      _applyPull();
    });
  }

  void _applyPull() {
    final VerseRangePicker(:first, :last, :maxVerses, :verseCount) = widget;
    // The number of cards before the handle.
    final cards = ((_pullX + _controller!.offset - _margin + _gap / 2) / _pitch)
        .round();
    if (_pullsFirst!) {
      final int least = math.max(1, last - maxVerses + 1);
      final moved = (cards + 1).clamp(least, last);
      if (moved == first) return;
      widget.onChanged(moved, last, moved);
    } else {
      final int most = math.min(verseCount, first + maxVerses - 1);
      final moved = cards.clamp(first, most);
      if (moved == last) return;
      widget.onChanged(first, moved, moved);
    }
    HapticFeedback.selectionClick();
  }

  void _release() {
    _autoScroll?.cancel();
    _autoScroll = null;
    _pullsFirst = null;
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final VerseRangePicker(:first, :last, :verseCount, :maxVerses) = widget;
    final isWhole = first == 1 && last == verseCount;

    return LayoutBuilder(
      builder: (context, constraints) {
        // What is above and below the cards; more with a large text.
        final texts = MediaQuery.textScalerOf(context).scale(164) + 8;
        const ratio = 138 / 246;
        final byHeight =
            (constraints.maxHeight - texts - 2 * _frame).clamp(130.0, 330.0) *
            ratio;
        _setCardWidth(math.min(byHeight, constraints.maxWidth * 0.36));

        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 20, end: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.surahName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: colorScheme.brightness == Brightness.dark
                                ? colorScheme.secondary
                                : const Color(0xFF8A7430),
                          ),
                        ),
                      ),
                      // A long surah does not fit in one video.
                      if (verseCount <= maxVerses)
                        TextButton(
                          key: const ValueKey('share-range-all'),
                          onPressed: isWhole
                              ? null
                              : () => widget.onChanged(1, verseCount, first),
                          style: TextButton.styleFrom(
                            foregroundColor: colorScheme.primaryInk,
                            minimumSize: const Size(48, 44),
                          ),
                          child: Text(
                            localizations.shareWholeSurah,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        )
                      else
                        const SizedBox(height: 44),
                    ],
                  ),
                ),
                Column(
                  children: [
                    _buildStrip(localizations, colorScheme),
                    _buildDurations(theme),
                  ],
                ),
                Column(
                  children: [
                    const SizedBox(height: 10),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: _VideoLengthBar(
                        durations: [
                          for (var verse = first; verse <= last; verse++)
                            widget.durationOf(verse),
                        ],
                        isUnknown: widget.isDurationUnknown,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildSummary(localizations, theme),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Keeps the same verse in place when the room for the cards changes.
  void _setCardWidth(double width) {
    final controller = _controller;
    if (controller == null) {
      _cardWidth = width;
      _controller = ScrollController(
        // The verse before shows that there are others on that side.
        initialScrollOffset: math.max(0, (widget.first - 1.4) * _pitch),
      );
    } else if (width != _cardWidth) {
      final verses = controller.hasClients ? controller.offset / _pitch : 0.0;
      _cardWidth = width;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !controller.hasClients) return;
        controller.jumpTo(
          (verses * _pitch).clamp(0, controller.position.maxScrollExtent),
        );
      });
    }
  }

  Widget _buildStrip(AppLocalizations localizations, ColorScheme colorScheme) {
    final VerseRangePicker(:first, :last, :verseCount) = widget;
    final height = _cardWidth * 246 / 138;
    final frameWidth = (last - first + 1) * _pitch - _gap + 2 * _frame;
    final accent = colorScheme.primaryInk;

    return SizedBox(
      key: _strip,
      height: height + 2 * _frame,
      child: Stack(
        clipBehavior: Clip.hardEdge,
        children: [
          Positioned.fill(
            child: ListView.builder(
              controller: _controller,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsetsDirectional.only(
                start: _margin,
                end: _margin - _gap,
              ),
              itemExtent: _pitch,
              itemCount: verseCount,
              itemBuilder: (context, index) => Align(
                alignment: AlignmentDirectional.centerStart,
                child: _buildCard(index + 1, height, localizations),
              ),
            ),
          ),
          AnimatedBuilder(
            animation: _controller!,
            builder: (context, _) {
              final offset = _controller!.hasClients
                  ? _controller!.offset
                  : _controller!.initialScrollOffset;
              final start = _margin - _frame + (first - 1) * _pitch - offset;
              return Stack(
                children: [
                  PositionedDirectional(
                    start: start,
                    top: 0,
                    bottom: 0,
                    width: frameWidth,
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _FramePainter(
                          color: accent,
                          cards: last - first + 1,
                          cardWidth: _cardWidth,
                        ),
                      ),
                    ),
                  ),
                  for (final isFirst in const [true, false])
                    PositionedDirectional(
                      start:
                          (isFirst ? start : start + frameWidth) -
                          24 +
                          (isFirst ? _frame / 2 : -_frame / 2),
                      top: 0,
                      bottom: 0,
                      width: 48,
                      child: Center(
                        child: _Handle(
                          key: ValueKey(
                            isFirst ? 'share-range-first' : 'share-range-last',
                          ),
                          color: accent,
                          onPull: (position) => _pull(isFirst, position),
                          onRelease: _release,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCard(int verse, double height, AppLocalizations localizations) {
    final VerseRangePicker(:first, :last) = widget;
    final isChosen = verse >= first && verse <= last;
    final isNext = verse == first - 1 || verse == last + 1;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onVerseShown(verse);
    });
    return Semantics(
      button: true,
      selected: isChosen,
      label: localizations.shareVerseLabel(verse),
      excludeSemantics: true,
      onTap: () => _tap(verse),
      child: GestureDetector(
        key: ValueKey('share-range-verse-$verse'),
        onTap: () => _tap(verse),
        child: SizedBox(
          width: _cardWidth,
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              AnimatedOpacity(
                duration: const Duration(milliseconds: 150),
                opacity: isChosen ? 1 : 0.5,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    boxShadow: const [
                      BoxShadow(color: Colors.black12, blurRadius: 6),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: RepaintBoundary(
                      child: FittedBox(child: widget.cardBuilder(verse)),
                    ),
                  ),
                ),
              ),
              if (isNext)
                PositionedDirectional(
                  end: 8,
                  bottom: 8,
                  child: Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.add,
                      size: 20,
                      color: Theme.of(context).colorScheme.onPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The number and the length of each card, moving with it.
  Widget _buildDurations(ThemeData theme) {
    final VerseRangePicker(:first, :last, :verseCount) = widget;
    final style = theme.textTheme.labelMedium?.copyWith(
      fontWeight: FontWeight.w600,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    return LayoutBuilder(
      builder: (context, constraints) => SizedBox(
        height: MediaQuery.textScalerOf(context).scale(18) + 8,
        child: ClipRect(
          child: AnimatedBuilder(
            animation: _controller!,
            builder: (context, _) {
              final offset = _controller!.hasClients
                  ? _controller!.offset
                  : _controller!.initialScrollOffset;
              final from = ((offset - _margin) / _pitch).floor() + 1;
              final to = ((offset + constraints.maxWidth) / _pitch).ceil() + 1;
              return Stack(
                children: [
                  for (
                    var verse = math.max(1, from);
                    verse <= math.min(verseCount, to);
                    verse++
                  )
                    PositionedDirectional(
                      start: _margin + (verse - 1) * _pitch - offset,
                      width: _cardWidth,
                      bottom: 0,
                      child: Text(
                        switch (widget.durationOf(verse)) {
                          null => '$verse',
                          final duration =>
                            '$verse · ${formatVideoLength(duration)}',
                        },
                        maxLines: 1,
                        textAlign: TextAlign.center,
                        style: style?.copyWith(
                          color: verse >= first && verse <= last
                              ? theme.colorScheme.primaryInk
                              : theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildSummary(AppLocalizations localizations, ThemeData theme) {
    final VerseRangePicker(:first, :last) = widget;
    final colorScheme = theme.colorScheme;
    final count = localizations.versesCount(last - first + 1);
    Duration? total = Duration.zero;
    for (var verse = first; verse <= last; verse++) {
      final duration = widget.durationOf(verse);
      total = total == null || duration == null ? null : total + duration;
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text.rich(
                  TextSpan(
                    text: first == last
                        ? localizations.shareVerseLabel(first)
                        : localizations.shareToolVersesRange(first, last),
                    children: [
                      TextSpan(
                        text:
                            '  ${total == null ? count : '$count · ${formatVideoLength(total)}'}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  key: const ValueKey('share-range-summary'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFamily: 'Poppins',
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                Text(
                  first == last
                      ? localizations.shareTapToAdd
                      : localizations.shareTapToRemove,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          FilledButton(
            key: const ValueKey('share-range-done'),
            onPressed: widget.onDone,
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              minimumSize: const Size(52, 44),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              MaterialLocalizations.of(context).okButtonLabel,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

/// A full green box behind the chosen cards, with holes for them.
class _FramePainter extends CustomPainter {
  const _FramePainter({
    required this.color,
    required this.cards,
    required this.cardWidth,
  });

  final Color color;
  final int cards;
  final double cardWidth;

  @override
  void paint(Canvas canvas, Size size) {
    const frame = _VerseRangePickerState._frame;
    const gap = _VerseRangePickerState._gap;
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)),
      );
    for (var i = 0; i < cards; i++) {
      path.addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            frame + i * (cardWidth + gap),
            frame,
            cardWidth,
            size.height - 2 * frame,
          ),
          const Radius.circular(10),
        ),
      );
    }
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.cards != cards ||
      oldDelegate.cardWidth != cardWidth;
}

/// An end of the frame, to pull. Screen readers have the cards instead.
class _Handle extends StatelessWidget {
  const _Handle({
    super.key,
    required this.color,
    required this.onPull,
    required this.onRelease,
  });

  final Color color;
  final ValueChanged<Offset> onPull;
  final VoidCallback onRelease;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: (details) => onPull(details.globalPosition),
      onHorizontalDragEnd: (_) => onRelease(),
      onHorizontalDragCancel: onRelease,
      child: SizedBox(
        width: 48,
        height: 96,
        child: Center(
          child: Container(
            width: 16,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Container(
              width: 3,
              height: 20,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The length of the video, one piece for each verse, on the scale of what
/// the app can build. The middle is what a WhatsApp status plays in full.
class _VideoLengthBar extends StatelessWidget {
  const _VideoLengthBar({required this.durations, required this.isUnknown});

  final List<Duration?> durations;
  final bool isUnknown;

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final style = theme.textTheme.bodySmall?.copyWith(
      color: colorScheme.onSurfaceVariant,
      height: 1.3,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    const most = VerseVideoLimits.maxDuration;
    final known = [
      if (!durations.contains(null))
        for (final duration in durations) duration!.inMilliseconds,
    ];
    final total = known.fold(0, (sum, length) => sum + length);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CustomPaint(
          size: const Size.fromHeight(8),
          painter: _LengthPainter(
            pieces: [for (final length in known) length / most.inMilliseconds],
            color: total > most.inMilliseconds
                ? colorScheme.errorInk
                : colorScheme.primaryInk,
            track: colorScheme.onSurface.withValues(alpha: 0.1),
            tick: colorScheme.onSurfaceVariant,
            direction: Directionality.of(context),
          ),
        ),
        const SizedBox(height: 4),
        if (isUnknown)
          Text(localizations.shareLengthUnknown, maxLines: 2, style: style)
        else
          Row(
            children: [
              Text(formatVideoLength(Duration.zero), style: style),
              Expanded(
                child: Text(
                  localizations.shareStatusLimit(
                    formatVideoLength(VerseVideoLimits.statusDuration),
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: style,
                ),
              ),
              Text(formatVideoLength(most), style: style),
            ],
          ),
      ],
    );
  }
}

class _LengthPainter extends CustomPainter {
  const _LengthPainter({
    required this.pieces,
    required this.color,
    required this.track,
    required this.tick,
    required this.direction,
  });

  /// Lengths of the verses, 1 being the whole bar.
  final List<double> pieces;
  final Color color;
  final Color track;
  final Color tick;
  final TextDirection direction;

  @override
  void paint(Canvas canvas, Size size) {
    if (direction == TextDirection.rtl) {
      canvas
        ..translate(size.width, 0)
        ..scale(-1, 1);
    }
    final bar = Offset.zero & size;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(bar, const Radius.circular(4)))
      ..drawRect(bar, Paint()..color = track);
    var start = 0.0;
    for (final piece in pieces) {
      final width = piece * size.width;
      canvas.drawRect(
        Rect.fromLTWH(start, 0, math.max(width - 1.5, 1), size.height),
        Paint()..color = color,
      );
      start += width;
    }
    canvas
      ..drawRect(
        Rect.fromLTWH(size.width / 2 - 0.75, 0, 1.5, size.height),
        Paint()..color = tick,
      )
      ..restore();
  }

  @override
  bool shouldRepaint(_LengthPainter oldDelegate) => true;
}
