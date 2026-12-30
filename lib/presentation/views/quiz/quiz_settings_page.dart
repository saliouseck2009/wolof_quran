import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/quiz_sounds.dart';
import '../../../domain/entities/quiz/mastery.dart' show MasteryWay;
import '../../../domain/entities/quiz/quiz_features.dart';
import '../../../domain/entities/quiz/quiz_rules.dart';
import '../../../domain/entities/quiz/quiz_settings.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/memorisation_usecases.dart';
import '../../../domain/repositories/quiz/quiz_audio_storage_repository.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_settings_rows.dart';
import '../../widgets/quiz/quiz_sheet.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'quiz_audio_storage_page.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';
import 'reminder_sheet.dart';

/// FunReglages: the reminder, the recitation (when Devine is there),
/// sounds, vibrations, helps and the challenge timer, and « Recommencer à
/// zéro » (FunReset).
class QuizSettingsPage extends StatelessWidget {
  static const String routeName = '/quiz-reglages';

  final QuizServices? services;

  /// The recitation files, or null to hide the « Récitation » group.
  final QuizAudioStorageLoader? audioStorage;

  const QuizSettingsPage({super.key, this.services, this.audioStorage});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    final loadStorage = audioStorage ?? registeredQuizAudioStorage;
    return QuizLoading<
      (QuizSettings, QuizTexts, QuizRules, QuizAudioStorageRepository?)
    >(
      load: () async {
        final rules = await services.rules.rules();
        return (
          await services.settings.settings(),
          await services.textsRepository.texts(),
          rules,
          await loadStorage(rules),
        );
      },
      builder: (context, value, reload) => _SettingsView(
        services: services,
        settings: value.$1,
        texts: value.$2,
        rules: value.$3,
        audioStorage: value.$4,
        reload: reload,
      ),
    );
  }
}

class _SettingsView extends StatelessWidget {
  final QuizServices services;
  final QuizSettings settings;
  final QuizTexts texts;
  final QuizRules rules;
  final QuizAudioStorageRepository? audioStorage;
  final VoidCallback reload;

  const _SettingsView({
    required this.services,
    required this.settings,
    required this.texts,
    required this.rules,
    required this.audioStorage,
    required this.reload,
  });

  Future<void> _save(QuizSettings next, {bool reminder = false}) async {
    await services.settings.save(next);
    if (reminder) await services.syncReminder();
    reload();
  }

  Future<void> _toggleReminder(bool on) async {
    if (on && !await services.syncReminder.requestPermission()) {
      reload();
      return;
    }
    await _save(settings.copyWith(reminderEnabled: on), reminder: true);
  }

  Future<void> _toggleSounds(bool on) async {
    // Hear what was just switched on.
    if (on) unawaited(services.sounds?.play(QuizSound.right));
    await _save(settings.copyWith(sounds: on));
  }

  Future<void> _changeMoment(BuildContext context) async {
    await showReminderSheet(
      context,
      services: services,
      texts: texts,
      offer: false,
    );
    reload();
  }

  Future<void> _reset(BuildContext context) async {
    final summary = await ResetSummary.load(services);
    if (!context.mounted) return;
    final erase = await showQuizSheet<bool>(
      context: context,
      builder: (_) => ResetSheet(texts: texts, summary: summary),
    );
    if (erase != true) return;
    await services.resetQuiz();
    if (context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final moment = texts.of(
      settings.reminderMinutes != null
          ? QuizTextKeys.reglagesMomentLibre
          : switch (settings.reminderMoment) {
              ReminderMoment.fajr => QuizTextKeys.reglagesMomentFajr,
              ReminderMoment.midi => QuizTextKeys.reglagesMomentMidi,
              ReminderMoment.soir => QuizTextKeys.reglagesMomentSoir,
            },
    );
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: ListView(
          padding: QuizLayout.padding(
            context,
            const EdgeInsets.fromLTRB(8, 8, 8, 24),
          ),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: Icon(
                    Icons.chevron_left_rounded,
                    color: c.ink,
                    size: 28,
                  ),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                ),
                Expanded(
                  child: Text(
                    texts.of(QuizTextKeys.reglagesTitre),
                    style: QuizTextStyles.poppins(
                      size: 20,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  QuizSettingsGroup(
                    title: texts.of(QuizTextKeys.reglagesGroupeRappel),
                    rows: [
                      QuizSwitchRow(
                        key: const ValueKey('setting-reminder'),
                        title: texts.of(QuizTextKeys.reglagesRappel),
                        subtitle: texts.of(QuizTextKeys.reglagesRappelTexte),
                        value: settings.reminderEnabled,
                        onChanged: _toggleReminder,
                      ),
                      QuizActionRow(
                        key: const ValueKey('setting-moment'),
                        title: texts.of(QuizTextKeys.reglagesMoment),
                        subtitle: texts.of(QuizTextKeys.reglagesMomentTexte, {
                          'moment': moment,
                          'heure': reminderTimeText(
                            rules.reminderMinutesFor(settings),
                          ),
                        }),
                        action: texts.of(QuizTextKeys.reglagesChanger),
                        actionColor: c.green,
                        onTap: () => _changeMoment(context),
                      ),
                    ],
                  ),
                  if (audioStorage case final storage?)
                    QuizSettingsGroup(
                      title: texts.of(QuizTextKeys.reglagesGroupeRecitation),
                      rows: [
                        QuizActionRow(
                          key: const ValueKey('setting-reciter'),
                          title: texts.of(QuizTextKeys.reglagesRecitateur),
                          subtitle: texts
                              .of(QuizTextKeys.reglagesRecitateurBientot, {
                                'recitateur': texts.of(
                                  QuizTextKeys.reglagesRecitateurDefaut,
                                ),
                              }),
                        ),
                        QuizActionRow(
                          key: const ValueKey('setting-offline'),
                          title: texts.of(QuizTextKeys.reglagesHorsConnexion),
                          subtitle: texts.of(
                            QuizTextKeys.reglagesHorsConnexionTexteLots,
                          ),
                          action: texts.of(QuizTextKeys.reglagesGerer),
                          actionColor: c.green,
                          onTap: () async {
                            await Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                settings: const RouteSettings(
                                  name: QuizAudioStoragePage.routeName,
                                ),
                                builder: (_) => QuizAudioStoragePage(
                                  services: services,
                                  storage: storage,
                                ),
                              ),
                            );
                            reload();
                          },
                        ),
                      ],
                    ),
                  QuizSettingsGroup(
                    title: texts.of(QuizTextKeys.reglagesGroupeJeu),
                    rows: [
                      if (services.sounds != null)
                        QuizSwitchRow(
                          key: const ValueKey('setting-sounds'),
                          title: texts.of(QuizTextKeys.reglagesSons),
                          subtitle: texts.of(QuizTextKeys.reglagesSonsTexte),
                          value: settings.sounds,
                          onChanged: _toggleSounds,
                        ),
                      QuizSwitchRow(
                        key: const ValueKey('setting-vibrations'),
                        title: texts.of(QuizTextKeys.reglagesVibrations),
                        value: settings.vibrations,
                        onChanged: (on) =>
                            _save(settings.copyWith(vibrations: on)),
                      ),
                      QuizSwitchRow(
                        key: const ValueKey('setting-helps'),
                        title: texts.of(QuizTextKeys.reglagesCoupsDePouce),
                        subtitle: texts.of(
                          QuizTextKeys.reglagesCoupsDePouceTexte,
                        ),
                        value: settings.helps,
                        onChanged: (on) => _save(settings.copyWith(helps: on)),
                      ),
                      if (QuizFeatures(
                        rules,
                      ).isAvailable(QuizFeature.challenge))
                        QuizSwitchRow(
                          key: const ValueKey('setting-challenge-timer'),
                          title: texts.of(QuizTextKeys.reglagesChronoDefi),
                          subtitle: texts.of(
                            QuizTextKeys.reglagesChronoDefiTexte,
                          ),
                          value: settings.timed(rules.challengeTimerByDefault),
                          onChanged: (on) =>
                              _save(settings.copyWith(challengeTimer: on)),
                        ),
                    ],
                  ),
                  QuizSettingsGroup(
                    title: texts.of(QuizTextKeys.reglagesGroupeProgression),
                    rows: [
                      QuizActionRow(
                        key: const ValueKey('setting-reset'),
                        title: texts.of(QuizTextKeys.reglagesRecommencer),
                        subtitle: texts.of(
                          QuizTextKeys.reglagesRecommencerTexte,
                        ),
                        action: texts.of(QuizTextKeys.reglagesEffacer),
                        actionColor: c.danger,
                        onTap: () => _reset(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What « Recommencer à zéro » erases, shown in FunReset.
class ResetSummary {
  final int medals;
  final int stars;
  final int dueReviews;
  final int surahs;
  final int surahMedals;

  /// Verses learned on the mastery path.
  final int learnedVerses;

  /// Verses asked in the memorisation game.
  final int memorisedVerses;

  /// A record in the challenge.
  final bool challengeRecord;

  const ResetSummary({
    required this.medals,
    required this.stars,
    required this.dueReviews,
    this.surahs = 0,
    this.surahMedals = 0,
    this.learnedVerses = 0,
    this.memorisedVerses = 0,
    this.challengeRecord = false,
  });

  static Future<ResetSummary> load(QuizServices services) async {
    final catalog = await services.recits.catalog();
    final results = await services.progress.mancheResults();
    final collection = await services.collection?.call();
    final medals = catalog.recits
        .where((recit) => recit.mancheIds.every(results.containsKey))
        .length;
    return ResetSummary(
      medals: medals,
      stars: results.values.fold(0, (sum, r) => sum + r.bestStars),
      dueReviews: await services.countDueReviews(),
      surahs: collection?.completedCount ?? 0,
      surahMedals:
          collection?.surahs.where((s) => s.medalAt != null).length ?? 0,
      // Once, even learned by reading and by ear.
      learnedVerses: {
        if (services.mastery?.repository case final verses?)
          for (final way in MasteryWay.values)
            for (final MapEntry(key: surah, value: records)
                in (await verses.allVerses(way)).entries)
              for (final MapEntry(key: ayah, value: verse) in records.entries)
                if (verse.state.isLearned) (surah, ayah),
      }.length,
      memorisedVerses: memoLastByVerse(
        await services.progress.lastAnswers('memo:'),
      ).length,
      challengeRecord:
          (await services.challenge?.load())?.records.isNotEmpty ?? false,
    );
  }
}

/// FunReset: what will be erased, « Garder ma progression » or « Oui, tout
/// effacer ». Pops true to erase.
class ResetSheet extends StatelessWidget {
  final QuizTexts texts;
  final ResetSummary summary;

  const ResetSheet({super.key, required this.texts, required this.summary});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final s = summary;
    final lines = [
      if (s.medals > 0)
        s.medals == 1
            ? texts.of(QuizTextKeys.dialoguesResetMedaillesUne)
            : texts.of(QuizTextKeys.dialoguesResetMedailles, {'n': s.medals}),
      if (s.stars > 0)
        s.stars == 1
            ? texts.of(QuizTextKeys.dialoguesResetEtoilesUne)
            : texts.of(QuizTextKeys.dialoguesResetEtoiles, {'n': s.stars}),
      if (s.surahs > 0)
        s.surahs == 1
            ? texts.of(QuizTextKeys.dialoguesResetSouratesUne)
            : texts.of(QuizTextKeys.dialoguesResetSourates, {'n': s.surahs}),
      if (s.surahMedals > 0)
        s.surahMedals == 1
            ? texts.of(QuizTextKeys.dialoguesResetMedaillesSouratesUne)
            : texts.of(QuizTextKeys.dialoguesResetMedaillesSourates, {
                'n': s.surahMedals,
              }),
      if (s.learnedVerses > 0)
        s.learnedVerses == 1
            ? texts.of(QuizTextKeys.dialoguesResetVersetsUn)
            : texts.of(QuizTextKeys.dialoguesResetVersets, {
                'n': s.learnedVerses,
              }),
      if (s.memorisedVerses > 0)
        s.memorisedVerses == 1
            ? texts.of(QuizTextKeys.dialoguesResetMemorisationUn)
            : texts.of(QuizTextKeys.dialoguesResetMemorisation, {
                'n': s.memorisedVerses,
              }),
      if (s.challengeRecord) texts.of(QuizTextKeys.dialoguesResetDefi),
      texts.of(QuizTextKeys.dialoguesResetRevisions),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          texts.of(QuizTextKeys.dialoguesResetTitre),
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(
            size: 22,
            weight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          texts.of(QuizTextKeys.dialoguesResetTexte),
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(
            size: 14.5,
            height: 1.5,
            color: c.inkSecondary,
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: c.errorBackground,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final line in lines)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: c.error,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          line,
                          style: QuizTextStyles.poppins(
                            size: 14,
                            color: c.onError,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        QuizPrimaryButton(
          label: texts.of(QuizTextKeys.dialoguesResetGarder),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        Center(
          child: QuizTextButton(
            key: const ValueKey('reset-confirm'),
            label: texts.of(QuizTextKeys.dialoguesResetEffacer),
            color: c.onError,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ),
      ],
    );
  }
}
