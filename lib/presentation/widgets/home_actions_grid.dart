import 'package:flutter/material.dart';

import '../../l10n/generated/app_localizations.dart';
import '../utils/home_card_colors.dart';
import '../utils/open_surahs.dart';
import '../utils/quiz_entry_visibility.dart';
import '../views/mushaf_page.dart';
import '../views/quiz/quiz_entry_page.dart';
import '../views/reading_goals_page.dart';
import '../views/surah_audio_list_page.dart';

/// Home menu: one shortcut per entry, an icon on a rounded tile with its
/// name under it. Three per row on a phone, all on one row when there is
/// enough width (a tablet in portrait), two when the text is enlarged. A
/// new entry only needs a [_Shortcut] appended to the list.
class HomeActionsGrid extends StatelessWidget {
  /// Shows the quiz; by default as [isQuizEntryVisible] says.
  final bool? quizEntry;

  const HomeActionsGrid({super.key, this.quizEntry});

  static const double _gap = 16;

  /// Narrowest column that holds a tile and its name.
  static const double _minColumnWidth = 76;
  static const double _oneRowMinWidth = 560;

  @override
  Widget build(BuildContext context) {
    final quizEntry = this.quizEntry;
    if (quizEntry != null) return _grid(context, quizEntry);
    return QuizEntryVisibilityBuilder(builder: _grid);
  }

  Widget _grid(BuildContext context, bool showQuiz) {
    final localizations = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;

    final entries = [
      _Shortcut(
        icon: Icons.menu_book_rounded,
        label: localizations.surahs,
        routeName: '/surahs',
        open: openSurahs,
        background: homeAccentColor(colorScheme).withValues(alpha: 0.12),
      ),
      _Shortcut(
        icon: Icons.auto_stories_outlined,
        label: localizations.mushaf,
        routeName: MushafPage.routeName,
      ),
      _Shortcut(
        icon: Icons.headphones_outlined,
        label: localizations.recitation,
        routeName: SurahAudioListPage.routeName,
        background: homeGoldTint(colorScheme),
        iconColor: homeGoldInk(colorScheme),
      ),
      _Shortcut(
        icon: Icons.flag_outlined,
        label: localizations.homeGoals,
        routeName: ReadingGoalsPage.routeName,
      ),
      _Shortcut(
        icon: Icons.bookmark_outline_rounded,
        label: localizations.bookmarks,
        routeName: '/bookmarks',
      ),
      if (showQuiz)
        _Shortcut(
          icon: Icons.quiz_outlined,
          label: localizations.quizTile,
          routeName: QuizEntryPage.routeName,
        ),
    ];
    final minColumnWidth =
        MediaQuery.textScalerOf(context).scale(13) / 13 * _minColumnWidth;

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final fitting = ((width + _gap) / (minColumnWidth + _gap)).floor();
        final columns = width >= _oneRowMinWidth && fitting >= entries.length
            ? entries.length
            : fitting.clamp(2, 3);

        return Column(
          children: [
            for (var first = 0; first < entries.length; first += columns) ...[
              if (first > 0) const SizedBox(height: _gap),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var c = 0; c < columns; c++) ...[
                    if (c > 0) const SizedBox(width: _gap),
                    Expanded(
                      child: first + c < entries.length
                          ? _ShortcutTile(entry: entries[first + c])
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }
}

class _Shortcut {
  final IconData icon;
  final String label;
  final String routeName;

  /// Opens the entry when it is more than pushing [routeName].
  final void Function(BuildContext context)? open;

  /// Colors of the tile and of the icon; those of a home card when null.
  final Color? background;
  final Color? iconColor;

  const _Shortcut({
    required this.icon,
    required this.label,
    required this.routeName,
    this.open,
    this.background,
    this.iconColor,
  });
}

class _ShortcutTile extends StatelessWidget {
  final _Shortcut entry;

  const _ShortcutTile({required this.entry});

  static const double _tileSize = 64;
  static final BorderRadius _radius = BorderRadius.circular(22);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Semantics(
      button: true,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: _radius,
          onTap: () => switch (entry.open) {
            final open? => open(context),
            null => Navigator.pushNamed(context, entry.routeName),
          },
          child: Column(
            children: [
              Ink(
                width: _tileSize,
                height: _tileSize,
                decoration: BoxDecoration(
                  color: entry.background ?? homeCardColor(colorScheme),
                  borderRadius: _radius,
                ),
                child: Icon(
                  entry.icon,
                  size: 26,
                  color: entry.iconColor ?? homeAccentColor(colorScheme),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                entry.label,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Poppins',
                  fontSize: 13,
                  height: 1.35,
                  fontWeight: FontWeight.w500,
                  color: colorScheme.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
