import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_reminder_plan.dart';
import '../../../domain/entities/quiz/quiz_rules.dart';
import '../../../domain/entities/quiz/quiz_settings.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../widgets/quiz/hudhud.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_sheet.dart';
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

/// FunRappel. [offer]: after the first round, with Hudhud's question and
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
  // The preview shows tomorrow's reminder (« Je te fais signe demain »).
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
  bool _refused = false;
  bool _busy = false;

  Future<void> _activate() async {
    setState(() => _busy = true);
    final services = widget.services;
    final allowed = await services.syncReminder.requestPermission();
    final current = await services.settings.settings();
    await services.settings.save(
      current.copyWith(reminderEnabled: allowed, reminderMoment: _moment),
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

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final texts = widget.texts;
    final (title, body) = QuizReminderPlan.textsFor(widget.day, _moment, texts);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.offer) ...[
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Hudhud(size: 56),
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: c.background,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(18),
                      topRight: Radius.circular(18),
                      bottomRight: Radius.circular(18),
                      bottomLeft: Radius.circular(4),
                    ),
                  ),
                  child: Text(
                    texts.of(QuizTextKeys.hudhudRappelProposition),
                    style: QuizTextStyles.poppins(
                      size: 14.5,
                      height: 1.4,
                      color: c.ink,
                    ),
                  ),
                ),
              ),
            ],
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
                  selected: moment == _moment,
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
                  onTap: () => setState(() => _moment = moment),
                ),
              ),
            ],
          ],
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
      ReminderMoment.soir => (Icons.nightlight_round, const Color(0xFF2F5F8A)),
    };
    final border = selected ? c.green : c.warmBorder;
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFE3F1EC) : c.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: border, width: 2.5),
            boxShadow: [BoxShadow(color: border, offset: const Offset(0, 4))],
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
        gradient: LinearGradient(colors: [c.greenDark, c.green]),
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
                color: c.green,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.menu_book_outlined, color: c.surface),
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
