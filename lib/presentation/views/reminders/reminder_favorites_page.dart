import 'package:flutter/material.dart';
import '../../../domain/entities/reminders/reminder_card.dart';
import '../../../domain/repositories/reminder_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../service_locator.dart';

class ReminderFavoritesPage extends StatelessWidget {
  static const routeName = '/reminder-favorites';
  const ReminderFavoritesPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(AppLocalizations.of(context)!.dailyReminderTitle),
    ),
    body: FutureBuilder<List<ReminderCard>>(
      future: locator<ReminderRepository>().favorites(
        locale: Localizations.localeOf(context).languageCode,
      ),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final card in snapshot.data!)
              Card(
                child: ListTile(
                  title: Text(card.title),
                  subtitle: Text(
                    '${card.surah}:${card.startAyah}-${card.endAyah}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    tooltip: AppLocalizations.of(context)!.bookmark,
                    onPressed: () => locator<ReminderRepository>().setKept(
                      card.id,
                      null,
                      kind: card.kind,
                    ),
                  ),
                  onTap: () => Navigator.of(
                    context,
                  ).pushNamed('/reminder-feed', arguments: card),
                ),
              ),
          ],
        );
      },
    ),
  );
}
