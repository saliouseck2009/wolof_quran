import 'package:quran/quran.dart' as quran;

import '../../../domain/entities/reminders/reminder_card.dart';
import '../../../l10n/generated/app_localizations.dart';

/// Label of a reminder or invocation theme; the id itself when the app has
/// no label for it (a theme added to the content later).
String reminderThemeLabel(AppLocalizations l, String theme) => switch (theme) {
  'savoir_et_reflexion' => l.reminderThemeSavoirEtReflexion,
  'foi_et_tawhid' => l.reminderThemeFoiEtTawhid,
  'esperance_et_reconfort' => l.reminderThemeEsperanceEtReconfort,
  'gratitude' => l.reminderThemeGratitude,
  'vie_et_au_dela' => l.reminderThemeVieEtAuDela,
  'priere_et_adoration' => l.reminderThemePriereEtAdoration,
  'justice_et_honnetete' => l.reminderThemeJusticeEtHonnetete,
  'patience' => l.reminderThemePatience,
  'parole_et_comportement' => l.reminderThemeParoleEtComportement,
  'confiance_en_allah' => l.reminderThemeConfianceEnAllah,
  'invocation' => l.reminderThemeInvocation,
  'repentir' => l.reminderThemeRepentir,
  'parents_et_famille' => l.reminderThemeParentsEtFamille,
  'humilite' => l.reminderThemeHumilite,
  'misericorde_et_pardon' => l.reminderThemeMisericordeEtPardon,
  'generosite' => l.reminderThemeGenerosite,
  'protection' => l.reminderThemeProtection,
  'pardon_et_misericorde' => l.reminderThemePardonEtMisericorde,
  'aide_et_victoire' => l.reminderThemeAideEtVictoire,
  'guidance_et_fermete' => l.reminderThemeGuidanceEtFermete,
  'famille_et_descendance' => l.reminderThemeFamilleEtDescendance,
  'mort_et_au_dela' => l.reminderThemeMortEtAuDela,
  'bien_ici_bas_et_au_dela' => l.reminderThemeBienIciBasEtAuDela,
  'patience_et_epreuve' => l.reminderThemePatienceEtEpreuve,
  'savoir_et_sagesse' => l.reminderThemeSavoirEtSagesse,
  'parents' => l.reminderThemeParents,
  'acceptation_des_oeuvres' => l.reminderThemeAcceptationDesOeuvres,
  _ => theme,
};

/// Name of the surah of a card: transliterated, or in Arabic for an Arabic
/// screen.
String reminderSurahName(int surah, String locale) => locale == 'ar'
    ? quran.getSurahNameArabic(surah)
    : quran.getSurahName(surah);

/// « 94:5-6 », or « 94:5 » for one verse. In Arabic the numbers are
/// isolated left to right, or « 32:16-17 » would read « 17-32:16 ».
String reminderVerses(ReminderCard card, [String locale = 'fr']) {
  final verses = card.startAyah == card.endAyah
      ? '${card.surah}:${card.startAyah}'
      : '${card.surah}:${card.startAyah}-${card.endAyah}';
  return locale == 'ar' ? '\u2066$verses\u2069' : verses;
}

/// « Al-Inshirah 94:5-6 ».
String reminderReference(ReminderCard card, String locale) =>
    '${reminderSurahName(card.surah, locale)} ${reminderVerses(card, locale)}';
