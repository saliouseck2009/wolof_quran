import 'package:flutter/material.dart';

import '../../../core/navigation/surah_detail_arguments.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../cubits/search_cubit.dart';
import '../go_to_verse_dialog.dart';

/// The surah a search names ("kahf"): a tap opens it, the button asks for
/// the verse to open it on.
class SearchReferenceCard extends StatelessWidget {
  const SearchReferenceCard({super.key, required this.reference});

  final SearchReference reference;

  void _open(BuildContext context, int? verse) {
    Navigator.pushNamed(
      context,
      '/surah-detail',
      arguments: SurahDetailArguments(
        surahNumber: reference.surahNumber,
        initialAyahNumber: verse,
      ),
    );
  }

  Future<void> _pickVerse(BuildContext context) async {
    final verse = await showGoToVerseDialog(
      context,
      surahNumber: reference.surahNumber,
    );
    if (verse != null && context.mounted) _open(context, verse);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final isDark = colorScheme.brightness == Brightness.dark;
    final accent = isDark ? colorScheme.onSurface : colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Material(
        color: isDark
            ? colorScheme.surfaceContainer
            : colorScheme.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _open(context, null),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 12, 8, 12),
            child: Row(
              children: [
                Icon(Icons.menu_book_rounded, color: accent),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${reference.surahNumber}. ${reference.surahNameTranslated}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        reference.surahName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  onPressed: () => _pickVerse(context),
                  icon: const Icon(Icons.move_down, size: 18),
                  label: Text(localizations.goToVerse),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
