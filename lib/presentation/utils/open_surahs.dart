import 'package:flutter/material.dart';

import '../../core/navigation/surah_detail_arguments.dart';
import '../../core/navigation/surah_list_arguments.dart';
import '../../data/repositories/surah_place_repository.dart';

/// Opens the « Sourates » menu: the surah being read, where it was left, or
/// the list when there is nothing to resume. The list is under the surah
/// either way, so going back leads to it.
Future<void> openSurahs(BuildContext context) async {
  final place = await SurahPlaceRepository().read();
  // Touched twice: the first one has opened it.
  if (!context.mounted || !(ModalRoute.of(context)?.isCurrent ?? true)) return;
  final navigator = Navigator.of(context);
  if (place == null) {
    navigator.pushNamed('/surahs');
    return;
  }
  navigator
    ..pushNamed('/surahs', arguments: const SurahListArguments(covered: true))
    ..pushNamed(
      '/surah-detail',
      arguments: SurahDetailArguments(
        surahNumber: place.surah,
        // The first verse is under the header of the surah: nothing to skip.
        initialAyahNumber: place.ayah == 1 ? null : place.ayah,
        fromSurahList: true,
        resumed: true,
      ),
    );
}
