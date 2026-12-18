import 'package:flutter/material.dart';
import '../../../core/services/tafsir_verse_player.dart';
import '../../../domain/entities/reminders/reminder_card.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../service_locator.dart';

class ReminderTafsirPage extends StatelessWidget {
  static const routeName = '/reminder-tafsir';
  final ReminderCard card;
  const ReminderTafsirPage({super.key, required this.card});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(AppLocalizations.of(context)!.tafsirAudioSourceTitle),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(card.title, style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 20),
        for (var ayah = card.startAyah; ayah <= card.endAyah; ayah++)
          Card(
            child: ListTile(
              title: Text(AppLocalizations.of(context)!.verseLabel(ayah)),
              trailing: IconButton(
                icon: const Icon(Icons.play_arrow),
                onPressed: () async {
                  final ok = await locator<TafsirVersePlayer>().play(
                    card.surah,
                    ayah,
                  );
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          AppLocalizations.of(
                            context,
                          )!.dailyReminderUnavailable,
                        ),
                      ),
                    );
                  }
                },
              ),
            ),
          ),
      ],
    ),
  );
}
