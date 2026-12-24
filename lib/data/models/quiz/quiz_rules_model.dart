import 'dart:developer';

import '../../../domain/entities/quiz/quiz_badge.dart';
import '../../../domain/entities/quiz/quiz_rules.dart';
import '../../../domain/entities/quiz/surah_facts_catalog.dart';

/// Reads the `regles` pack. Each part falls back to its default when it
/// is missing or invalid, so a bad remote value cannot break the quiz.
class QuizRulesModel {
  const QuizRulesModel._();

  static QuizRules fromJson(Map<String, dynamic> json) {
    const defaults = QuizRules.defaults;
    final revision = json['revision'];
    final revisionMap = revision is Map ? revision : const {};

    final steps = revisionMap['paliers_jours'];
    final validSteps =
        steps is List &&
        steps.isNotEmpty &&
        steps.every((step) => step is int && step > 0) &&
        _increasing(steps.cast<int>());
    if (!validSteps) _warn('revision.paliers_jours', steps);

    final reviewSteps = validSteps
        ? List<int>.unmodifiable(steps.cast<int>())
        : defaults.reviewStepsDays;
    final errorStep = revisionMap['erreur_retour_palier'];
    final validErrorStep =
        errorStep is int && errorStep >= 1 && errorStep <= reviewSteps.length;
    if (!validErrorStep) _warn('revision.erreur_retour_palier', errorStep);

    final hintKeeps = revisionMap['indice_meme_palier'];
    if (hintKeeps is! bool) _warn('revision.indice_meme_palier', hintKeeps);

    final stars = json['etoiles'];
    final games = json['jeux'];
    final waves = json['vagues_actives'];
    final practice = json['jours_de_pratique'];
    final grace = practice is Map ? practice['grace_par_semaine'] : null;
    final validGrace = grace is int && grace >= 0 && grace <= 7;
    if (!validGrace) _warn('jours_de_pratique.grace_par_semaine', grace);

    final audio = json['audio'];
    final wifiOnly = audio is Map ? audio['wifi_seulement_par_defaut'] : null;
    if (wifiOnly is! bool) _warn('audio.wifi_seulement_par_defaut', wifiOnly);

    return QuizRules(
      reviewStepsDays: reviewSteps,
      errorReturnStep: validErrorStep ? errorStep : defaults.errorReturnStep,
      hintKeepsStep: hintKeeps is bool ? hintKeeps : defaults.hintKeepsStep,
      stars: stars is Map
          ? {
              for (final entry in stars.entries)
                if (int.tryParse('${entry.key}') != null &&
                    entry.value is String)
                  int.parse('${entry.key}'): entry.value as String,
            }
          : defaults.stars,
      games: games is Map
          ? {
              for (final entry in games.entries)
                if (entry.value is Map)
                  '${entry.key}': QuizGameRule(
                    active: (entry.value as Map)['active'] == true,
                    wave: _intOrNull((entry.value as Map)['vague']),
                    questionCount:
                        _intOrNull((entry.value as Map)['questions']) ??
                        _intOrNull(
                          (entry.value as Map)['entrainement_questions'],
                        ),
                    questionCounts: (entry.value as Map)['questions'] is List
                        ? ((entry.value as Map)['questions'] as List)
                              .whereType<int>()
                              .where((n) => n > 0)
                              .toList()
                        : null,
                    promotionScore: _intOrNull(
                      (entry.value as Map)['passage_niveau_suivant'],
                    ),
                    minVerses: _intOrNull((entry.value as Map)['versets_min']),
                    lives: _intOrNull((entry.value as Map)['vies']),
                    rightPoints: _intOrNull(
                      (entry.value as Map)['points_juste'],
                    ),
                    speedBonus: _intOrNull(
                      (entry.value as Map)['bonus_rapidite'],
                    ),
                    timerSeconds: _intOrNull((entry.value as Map)['chrono_s']),
                    timerByDefault:
                        (entry.value as Map)['chrono_par_defaut'] is bool
                        ? (entry.value as Map)['chrono_par_defaut'] as bool
                        : null,
                    languages: (entry.value as Map)['langues'] is List
                        ? ((entry.value as Map)['langues'] as List)
                              .whereType<String>()
                              .toList()
                        : null,
                  ),
            }
          : defaults.games,
      activeWaves: waves is List
          ? waves.whereType<int>().toSet()
          : defaults.activeWaves,
      gracePerWeek: validGrace ? grace : defaults.gracePerWeek,
      reminderMinutes: _reminderMinutes(json['rappel_heures']),
      surahTest: _surahTest(json['epreuve']),
      mastery: _mastery(json['maitrise']),
      badges: _badges(json['badges']),
      audioWifiOnlyByDefault: wifiOnly is bool
          ? wifiOnly
          : defaults.audioWifiOnlyByDefault,
    );
  }

  /// `epreuve`; a missing or absurd value keeps its default.
  static SurahTestRules _surahTest(Object? json) {
    const defaults = SurahTestRules();
    if (json is! Map) return defaults;
    int positive(String key, int fallback) {
      final value = _intOrNull(json[key]);
      return value != null && value > 0 ? value : fallback;
    }

    final threshold = json['seuil'];
    return SurahTestRules(
      threshold: threshold is num && threshold > 0 && threshold <= 1
          ? threshold.toDouble()
          : defaults.threshold,
      allUpToVerses: positive('tous_jusqu_a_versets', defaults.allUpToVerses),
      questionCount: positive('questions', defaults.questionCount),
      partVerses: positive('taille_partie_versets', defaults.partVerses),
    );
  }

  /// `maitrise`; a missing or absurd value keeps its default. Never under
  /// three choices, nor over the four the question screen can show.
  static MasteryRules _mastery(Object? json) {
    const defaults = MasteryRules();
    if (json is! Map) return defaults;
    int within(String key, int fallback, {int min = 1, int? max}) {
      final value = _intOrNull(json[key]);
      return value != null && value >= min && (max == null || value <= max)
          ? value
          : fallback;
    }

    final days = json['entretien_jours'];
    return MasteryRules(
      confirmationMax: within('confirmation_max', defaults.confirmationMax),
      checkDays:
          days is List &&
              days.isNotEmpty &&
              days.every((n) => n is int && n > 0) &&
              _increasing(days.cast<int>())
          ? days.cast<int>()
          : defaults.checkDays,
      checkMax: within('entretien_max', defaults.checkMax),
      stepVerses: within('versets_par_etape', defaults.stepVerses),
      stepWords: within('mots_par_etape', defaults.stepWords),
      choices: within('propositions', defaults.choices, min: 3, max: 4),
      longChoices: within(
        'propositions_verset_long',
        defaults.longChoices,
        min: 3,
        max: 4,
      ),
      longVerseWords: within('verset_long_mots', defaults.longVerseWords),
    );
  }

  /// `badges`; a missing or absurd value keeps its default.
  static BadgeRules _badges(Object? json) {
    const defaults = BadgeRules();
    if (json is! Map) return defaults;
    int positive(String key, int fallback, {int? max}) {
      final value = _intOrNull(json[key]);
      return value != null && value > 0 && (max == null || value <= max)
          ? value
          : fallback;
    }

    final month = json['un_mois'];
    final validMonth =
        month is List &&
        month.length == 2 &&
        month.every((n) => n is int && n > 0) &&
        (month[0] as int) <= (month[1] as int);
    return BadgeRules(
      weekDays: positive('une_semaine', defaults.weekDays),
      challengeOver: positive('defi_reussi', defaults.challengeOver),
      masteredCards: positive('memoire_solide', defaults.masteredCards),
      monthDays: validMonth ? month[0] as int : defaults.monthDays,
      monthWindow: validMonth ? month[1] as int : defaults.monthWindow,
      completedSurahs: positive(
        'demi_collection',
        defaults.completedSurahs,
        max: SurahFactsCatalog.surahCount,
      ),
      duelsWon: positive('champion_duel', defaults.duelsWon),
    );
  }

  /// `{"fajr": "06:30", …}`; an invalid time keeps its default.
  static Map<String, int> _reminderMinutes(Object? json) {
    final result = {...QuizRules.defaults.reminderMinutes};
    if (json is! Map) return result;
    for (final entry in json.entries) {
      final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch('${entry.value}');
      final hour = int.tryParse(match?.group(1) ?? '');
      final minute = int.tryParse(match?.group(2) ?? '');
      if (hour == null || minute == null || hour > 23 || minute > 59) {
        _warn('rappel_heures.${entry.key}', entry.value);
        continue;
      }
      result['${entry.key}'] = hour * 60 + minute;
    }
    return result;
  }

  static int? _intOrNull(Object? value) => value is int ? value : null;

  static bool _increasing(List<int> values) {
    for (var i = 1; i < values.length; i++) {
      if (values[i] <= values[i - 1]) return false;
    }
    return true;
  }

  static void _warn(String field, Object? value) =>
      log('QuizRules: invalid $field ($value), default used');
}
