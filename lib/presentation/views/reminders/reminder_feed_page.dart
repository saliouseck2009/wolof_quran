import 'package:flutter/material.dart';
import '../../../domain/entities/reminders/reminder_card.dart';
import '../../../domain/repositories/reminder_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../service_locator.dart';

class ReminderFeedPage extends StatefulWidget {
  static const routeName = '/reminder-feed';
  const ReminderFeedPage({super.key});
  @override
  State<ReminderFeedPage> createState() => _ReminderFeedPageState();
}

class _ReminderFeedPageState extends State<ReminderFeedPage> {
  late final Future<ReminderCard?> _card;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (mounted && !_loaded) {
      _loaded = true;
      _card = locator<ReminderRepository>().dailyReminder(
        localDate: DateTime.now().toIso8601String().substring(0, 10),
        locale: Localizations.localeOf(context).languageCode,
      );
    }
  }

  bool _loaded = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Scaffold(
      appBar: AppBar(title: Text(l.dailyReminderTitle)),
      body: FutureBuilder<ReminderCard?>(
        future: _card,
        builder: (context, snapshot) {
          final card = snapshot.data;
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (card == null) {
            return Center(child: Text(l.dailyReminderUnavailable));
          }
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(card.theme, style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 8),
              Text(
                card.title,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 20),
              Text(
                card.arabic,
                textDirection: TextDirection.rtl,
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              if (card.translation.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text(card.translation),
              ],
              const SizedBox(height: 20),
              Text('${card.surah}:${card.startAyah}-${card.endAyah}'),
            ],
          );
        },
      ),
    );
  }
}
