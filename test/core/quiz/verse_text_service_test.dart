import 'package:flutter_test/flutter_test.dart';
import 'package:quran/quran.dart' as quran;
import 'package:wolof_quran/core/quiz/verse_text_service.dart';
import 'package:wolof_quran/data/repositories/quiz/recits_repository_impl.dart';
import 'package:wolof_quran/domain/entities/quiz/recits_catalog.dart';

import '../../support/quiz/installed_dist.dart';

void main() {
  late InstalledDist dist;
  late RecitsCatalog catalog;
  late List<String> missing;
  late VerseTextService service;

  setUpAll(() async {
    dist = await InstalledDist.create();
    catalog = await RecitsRepositoryImpl(dist.store).catalog();
  });
  tearDownAll(() => dist.dispose());

  setUp(() {
    missing = [];
    service = VerseTextService(
      translation: catalog.translation,
      onMissing: (surah, ayah) => missing.add('$surah:$ayah'),
    );
  });

  test('28:9: Arabic from the package, French from the pack', () {
    expect(service.arabic(28, 9), quran.getVerse(28, 9));
    expect(
      service.translation(28, 9),
      startsWith('Et la femme de Pharaon dit'),
    );
    // Never the package translation: another edition.
    expect(
      service.translation(28, 9),
      isNot(
        quran.getVerseTranslation(
          28,
          9,
          translation: quran.Translation.frHamidullah,
        ),
      ),
    );
    expect(service.reference(28, 9), 'Al Qasas · 28:9');
    expect(missing, isEmpty);
  });

  test('a range: one reference, each verse with its texts', () {
    expect(service.reference(28, 7, 9), 'Al Qasas · 28:7-9');
    expect(service.reference(28, 9, 9), 'Al Qasas · 28:9');

    final verses = service.verses(28, 7, 9);
    expect(verses.map((v) => v.ayah), [7, 8, 9]);
    expect(verses.map((v) => v.arabic), [
      for (var ayah = 7; ayah <= 9; ayah++) quran.getVerse(28, ayah),
    ]);
    expect(verses.every((v) => v.translation != null), isTrue);
  });

  test('a verse missing from the pack: no French, reported', () {
    expect(service.translation(1, 1), isNull);
    expect(service.verses(1, 1).single.translation, isNull);
    expect(missing, ['1:1', '1:1']);
  });
}
