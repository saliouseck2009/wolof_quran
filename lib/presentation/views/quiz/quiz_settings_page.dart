import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_rules.dart';
import '../../../domain/entities/quiz/quiz_settings.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_sheet.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';
import 'reminder_sheet.dart';

/// FunReglages for the 1.5.0: the reminder, vibrations and helps, and
/// « Recommencer à zéro » (FunReset). The recitation group and the
/// challenge timer come with their games.
class QuizSettingsPage extends StatelessWidget {
  static const String routeName = '/quiz-reglages';

  final QuizServices? services;

  const QuizSettingsPage({super.key, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(QuizSettings, QuizTexts, QuizRules)>(
      load: () async => (
        await services.settings.settings(),
        await services.textsRepository.texts(),
        await services.rules.rules(),
      ),
      builder: (context, value, reload) => _SettingsView(
        services: services,
        settings: value.$1,
        texts: value.$2,
        rules: value.$3,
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
  final VoidCallback reload;

  const _SettingsView({
    required this.services,
    required this.settings,
    required this.texts,
    required this.rules,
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
    final moment = texts.of(switch (settings.reminderMoment) {
      ReminderMoment.fajr => QuizTextKeys.reglagesMomentFajr,
      ReminderMoment.midi => QuizTextKeys.reglagesMomentMidi,
      ReminderMoment.soir => QuizTextKeys.reglagesMomentSoir,
    });
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 24),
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
                  _Group(
                    title: texts.of(QuizTextKeys.reglagesGroupeRappel),
                    rows: [
                      _SwitchRow(
                        key: const ValueKey('setting-reminder'),
                        title: texts.of(QuizTextKeys.reglagesRappel),
                        subtitle: texts.of(QuizTextKeys.reglagesRappelTexte),
                        value: settings.reminderEnabled,
                        onChanged: _toggleReminder,
                      ),
                      _ActionRow(
                        key: const ValueKey('setting-moment'),
                        title: texts.of(QuizTextKeys.reglagesMoment),
                        subtitle: texts.of(QuizTextKeys.reglagesMomentTexte, {
                          'moment': moment,
                          'heure': reminderTimeText(
                            rules.reminderMinutesOf(settings.reminderMoment.id),
                          ),
                        }),
                        action: texts.of(QuizTextKeys.reglagesChanger),
                        actionColor: c.green,
                        onTap: () => _changeMoment(context),
                      ),
                    ],
                  ),
                  _Group(
                    title: texts.of(QuizTextKeys.reglagesGroupeJeu),
                    rows: [
                      _SwitchRow(
                        key: const ValueKey('setting-vibrations'),
                        title: texts.of(QuizTextKeys.reglagesVibrations),
                        value: settings.vibrations,
                        onChanged: (on) =>
                            _save(settings.copyWith(vibrations: on)),
                      ),
                      _SwitchRow(
                        key: const ValueKey('setting-helps'),
                        title: texts.of(QuizTextKeys.reglagesCoupsDePouce),
                        subtitle: texts.of(
                          QuizTextKeys.reglagesCoupsDePouceTexte,
                        ),
                        value: settings.helps,
                        onChanged: (on) => _save(settings.copyWith(helps: on)),
                      ),
                    ],
                  ),
                  _Group(
                    title: texts.of(QuizTextKeys.reglagesGroupeProgression),
                    rows: [
                      _ActionRow(
                        key: const ValueKey('setting-reset'),
                        title: texts.of(QuizTextKeys.reglagesRecommencer),
                        subtitle: texts.of(
                          QuizTextKeys.reglagesRecommencerTexte,
                        ),
                        action: texts.of(QuizTextKeys.reglagesEffacer),
                        actionColor: const Color(0xFFC0402B),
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

class _Group extends StatelessWidget {
  final String title;
  final List<Widget> rows;

  const _Group({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              title,
              style: QuizTextStyles.poppins(
                size: 12,
                weight: FontWeight.w700,
                letterSpacing: 0.9,
                color: c.onGold,
              ),
            ),
          ),
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              children: [
                for (var i = 0; i < rows.length; i++) ...[
                  if (i > 0) Divider(height: 1, color: c.border),
                  rows[i],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RowText extends StatelessWidget {
  final String title;
  final String? subtitle;

  const _RowText({required this.title, this.subtitle});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: QuizTextStyles.poppins(
            size: 15,
            weight: FontWeight.w600,
            color: c.ink,
          ),
        ),
        if (subtitle != null)
          Text(
            subtitle!,
            style: QuizTextStyles.poppins(
              size: 12.5,
              height: 1.35,
              color: c.inkMuted,
            ),
          ),
      ],
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _SwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: _RowText(title: title, subtitle: subtitle),
            ),
            const SizedBox(width: 12),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: c.surface,
              activeTrackColor: c.green,
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final String action;
  final Color actionColor;
  final VoidCallback onTap;

  const _ActionRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.action,
    required this.actionColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: _RowText(title: title, subtitle: subtitle),
              ),
              const SizedBox(width: 12),
              Text(
                action,
                style: QuizTextStyles.poppins(
                  size: 14,
                  weight: FontWeight.w700,
                  color: actionColor,
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: c.inkSecondary),
            ],
          ),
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

  const ResetSummary({
    required this.medals,
    required this.stars,
    required this.dueReviews,
  });

  static Future<ResetSummary> load(QuizServices services) async {
    final catalog = await services.recits.catalog();
    final results = await services.progress.mancheResults();
    final medals = catalog.recits
        .where((recit) => recit.mancheIds.every(results.containsKey))
        .length;
    return ResetSummary(
      medals: medals,
      stars: results.values.fold(0, (sum, r) => sum + r.bestStars),
      dueReviews: await services.countDueReviews(),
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
