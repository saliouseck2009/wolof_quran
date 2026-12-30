import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_reminder_plan.dart';
import '../../../domain/entities/quiz/quiz_rules.dart';
import '../../../domain/entities/quiz/quiz_settings.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../widgets/quiz/quiz_emblem.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_sheet.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'quiz_services.dart';

/// « 6 h 30 », « 13 h ».
String reminderTimeText(int minutesOfDay) {
  final hour = minutesOfDay ~/ 60;
  final minute = minutesOfDay % 60;
  return minute == 0
      ? '$hour h'
      : '$hour h ${minute.toString().padLeft(2, '0')}';
}

/// FunRappel. [offer]: after the first round, with a short question and
/// « Plus tard »; otherwise the moment is changed from the settings.
/// Activating asks for the notification permission; refused, the reminder
/// stays off and the sheet says how to allow it.
Future<void> showReminderSheet(
  BuildContext context, {
  required QuizServices services,
  required QuizTexts texts,
  required bool offer,
}) async {
  final settings = await services.settings.settings();
  final rules = await services.rules.rules();
  // The preview shows tomorrow's reminder (« Veux-tu un rappel demain ? »).
  final day = await services.syncReminder.day(
    services.clock.today().addDays(1),
  );
  if (offer) {
    await services.settings.save(settings.copyWith(reminderOffered: true));
  }
  if (!context.mounted) return;
  await showQuizSheet<void>(
    context: context,
    builder: (_) => ReminderSheet(
      services: services,
      texts: texts,
      rules: rules,
      initial: settings,
      day: day,
      offer: offer,
    ),
  );
}

class ReminderSheet extends StatefulWidget {
  final QuizServices services;
  final QuizTexts texts;
  final QuizRules rules;
  final QuizSettings initial;
  final QuizReminderDay day;
  final bool offer;

  const ReminderSheet({
    super.key,
    required this.services,
    required this.texts,
    required this.rules,
    required this.initial,
    required this.day,
    required this.offer,
  });

  @override
  State<ReminderSheet> createState() => _ReminderSheetState();
}

class _ReminderSheetState extends State<ReminderSheet> {
  late ReminderMoment _moment = widget.initial.reminderMoment;

  /// The time chosen freely; null when it is the one of [_moment].
  late int? _minutes = widget.initial.reminderMinutes;
  bool _refused = false;
  bool _busy = false;

  Future<void> _activate() async {
    setState(() => _busy = true);
    final services = widget.services;
    final allowed = await services.syncReminder.requestPermission();
    final current = await services.settings.settings();
    await services.settings.save(
      current.copyWith(
        reminderEnabled: allowed,
        reminderMoment: _moment,
        reminderMinutes: () => _minutes,
      ),
    );
    await services.syncReminder();
    if (!mounted) return;
    if (allowed) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _refused = true;
        _busy = false;
      });
    }
  }

  Future<void> _chooseTime() async {
    final shown = _minutes ?? widget.rules.reminderMinutesOf(_moment.id);
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: shown ~/ 60, minute: shown % 60),
      // As the times are written here: « 20 h 30 ».
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
        child: child!,
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _minutes = picked.hour * 60 + picked.minute;
      _moment = ReminderMoment.around(_minutes!);
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final texts = widget.texts;
    final (title, body) = QuizReminderPlan.textsFor(widget.day, _moment, texts);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.offer) ...[
          QuizMessageCard(
            icon: Icons.notifications_active_rounded,
            text: texts.of(QuizTextKeys.messagesRappelProposition),
            background: c.background,
          ),
          const SizedBox(height: 14),
        ],
        Text(
          texts.of(QuizTextKeys.reglagesRappelTitre),
          style: QuizTextStyles.poppins(
            size: 21,
            weight: FontWeight.w800,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            for (final moment in ReminderMoment.values) ...[
              if (moment != ReminderMoment.values.first)
                const SizedBox(width: 10),
              Expanded(
                child: _MomentCard(
                  key: ValueKey('moment-${moment.id}'),
                  moment: moment,
                  selected: _minutes == null && moment == _moment,
                  label: texts.of(switch (moment) {
                    ReminderMoment.fajr => QuizTextKeys.reglagesMomentFajr,
                    ReminderMoment.midi => QuizTextKeys.reglagesMomentMidi,
                    ReminderMoment.soir => QuizTextKeys.reglagesMomentSoir,
                  }),
                  time: texts.of(QuizTextKeys.reglagesRappelVers, {
                    'heure': reminderTimeText(
                      widget.rules.reminderMinutesOf(moment.id),
                    ),
                  }),
                  onTap: () => setState(() {
                    _moment = moment;
                    _minutes = null;
                  }),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        _FreeTimeCard(
          key: const ValueKey('moment-libre'),
          label: texts.of(QuizTextKeys.reglagesMomentLibre),
          time: switch (_minutes) {
            null => null,
            final minutes => texts.of(QuizTextKeys.reglagesRappelVers, {
              'heure': reminderTimeText(minutes),
            }),
          },
          onTap: _chooseTime,
        ),
        const SizedBox(height: 16),
        Text(
          texts.of(QuizTextKeys.reglagesRappelApercu),
          style: QuizTextStyles.poppins(
            size: 12.5,
            weight: FontWeight.w700,
            letterSpacing: 0.5,
            color: c.inkSecondary,
          ),
        ),
        const SizedBox(height: 10),
        _NotificationPreview(
          app: texts.of(QuizTextKeys.reglagesRappelApercuApp),
          when: texts.of(QuizTextKeys.reglagesRappelApercuQuand),
          title: title,
          body: body,
        ),
        if (_refused) ...[
          const SizedBox(height: 12),
          Text(
            texts.of(QuizTextKeys.reglagesRappelRefus),
            key: const ValueKey('reminder-refused'),
            style: QuizTextStyles.poppins(size: 13.5, color: c.onError),
          ),
        ],
        const SizedBox(height: 16),
        QuizPrimaryButton(
          label: texts.of(
            widget.offer
                ? QuizTextKeys.reglagesRappelActiver
                : QuizTextKeys.reglagesRappelEnregistrer,
          ),
          icon: Icons.notifications_none_rounded,
          onPressed: _busy ? null : _activate,
        ),
        if (widget.offer)
          Center(
            child: QuizTextButton(
              label: texts.of(QuizTextKeys.reglagesRappelPlusTard),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
      ],
    );
  }
}

class _MomentCard extends StatelessWidget {
  final ReminderMoment moment;
  final bool selected;
  final String label;
  final String time;
  final VoidCallback onTap;

  const _MomentCard({
    super.key,
    required this.moment,
    required this.selected,
    required this.label,
    required this.time,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final (IconData icon, Color iconColor) = switch (moment) {
      ReminderMoment.fajr => (Icons.wb_twilight_rounded, c.goldDeep),
      ReminderMoment.midi => (Icons.wb_sunny_rounded, c.streak),
      ReminderMoment.soir => (Icons.nightlight_round, c.recitTiles[3].$2),
    };
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: quizChoiceDecoration(
            c,
            selected: selected,
            radius: quizCardRadius,
            onCard: true,
          ),
          child: Column(
            children: [
              Icon(icon, color: iconColor, size: 28),
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: QuizTextStyles.poppins(
                  size: 14.5,
                  weight: FontWeight.w800,
                  color: c.ink,
                ),
              ),
              Text(
                time,
                textAlign: TextAlign.center,
                style: QuizTextStyles.poppins(size: 12, color: c.inkSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the clock of the phone; selected once a time is chosen.
class _FreeTimeCard extends StatelessWidget {
  final String label;

  /// Null until one is chosen.
  final String? time;
  final VoidCallback onTap;

  const _FreeTimeCard({
    super.key,
    required this.label,
    required this.time,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Semantics(
      button: true,
      selected: time != null,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          decoration: quizChoiceDecoration(
            c,
            selected: time != null,
            radius: quizCardRadius,
            onCard: true,
          ),
          child: Row(
            children: [
              Icon(Icons.schedule_rounded, color: c.green, size: 24),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: QuizTextStyles.poppins(
                    size: 14.5,
                    weight: FontWeight.w800,
                    color: c.ink,
                  ),
                ),
              ),
              if (time case final time?)
                Text(
                  time,
                  style: QuizTextStyles.poppins(
                    size: 13,
                    color: c.inkSecondary,
                  ),
                ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, color: c.inkSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationPreview extends StatelessWidget {
  final String app;
  final String when;
  final String title;
  final String body;

  const _NotificationPreview({
    required this.app,
    required this.when,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [c.greenDark, c.greenHeader]),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.surface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: c.greenFill,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.menu_book_outlined, color: c.onFill),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          app,
                          style: QuizTextStyles.poppins(
                            size: 12.5,
                            weight: FontWeight.w700,
                            color: c.inkSecondary,
                          ),
                        ),
                      ),
                      Text(
                        when,
                        style: QuizTextStyles.poppins(
                          size: 12.5,
                          color: c.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    title,
                    style: QuizTextStyles.poppins(
                      size: 15,
                      weight: FontWeight.w700,
                      height: 1.35,
                      color: c.ink,
                    ),
                  ),
                  Text(
                    body,
                    style: QuizTextStyles.poppins(
                      size: 14,
                      color: c.inkSecondary,
                    ),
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
