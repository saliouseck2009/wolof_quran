import 'package:flutter/material.dart';

import '../../../core/helpers/hafs_text.dart';
import '../../utils/home_card_colors.dart';
import '../../../domain/entities/reminders/reminder_card.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'reminder_feed_page.dart';
import 'reminder_invocations.dart';
import 'reminder_services.dart';
import 'reminder_texts.dart';
import '../../widgets/app_loader.dart';

/// FunRappelFavoris: the kept reminders and invocations, newest first.
class ReminderFavoritesPage extends StatefulWidget {
  static const routeName = '/reminder-favorites';

  const ReminderFavoritesPage({super.key, this.services});

  final ReminderServices? services;

  @override
  State<ReminderFavoritesPage> createState() => _ReminderFavoritesPageState();
}

class _ReminderFavoritesPageState extends State<ReminderFavoritesPage> {
  late final ReminderServices _services =
      widget.services ?? ReminderServices.registered;
  Future<List<ReminderCard>>? _favorites;
  var _locale = 'fr';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _locale = Localizations.localeOf(context).languageCode;
    _favorites ??= _load();
  }

  Future<List<ReminderCard>> _load() =>
      _services.repository.favorites(locale: _locale);

  void _reload() {
    final next = _load();
    setState(() {
      _favorites = next;
    });
  }

  Future<void> _open(ReminderCard card) async {
    final navigator = Navigator.of(context);
    if (card.kind == ReminderKind.invocation) {
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => ReminderInvocationPage(
            cards: [card],
            initialIndex: 0,
            services: _services,
          ),
        ),
      );
    } else {
      await navigator.push(
        MaterialPageRoute<void>(
          builder: (_) =>
              ReminderFeedPage(startCardId: card.id, services: _services),
        ),
      );
    }
    if (mounted) _reload();
  }

  Future<void> _remove(ReminderCard card) async {
    await _services.repository.setKept(card.id, null, kind: card.kind);
    if (mounted) _reload();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return FutureBuilder<List<ReminderCard>>(
      future: _favorites,
      builder: (context, snapshot) {
        final cards = snapshot.data;
        return Scaffold(
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(l.reminderMine),
                if (cards != null)
                  Text(
                    l.reminderKeptCount(cards.length),
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ),
          ),
          body: cards == null
              ? const Center(child: AppLoader())
              : cards.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                      l.reminderNoFavorites,
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                  itemCount: cards.length,
                  itemBuilder: (context, index) => _FavoriteTile(
                    card: cards[index],
                    onOpen: () => _open(cards[index]),
                    onRemove: () => _remove(cards[index]),
                  ),
                ),
        );
      },
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({
    required this.card,
    required this.onOpen,
    required this.onRemove,
  });

  final ReminderCard card;
  final VoidCallback onOpen;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: homeCardColor(colors),
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 6, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: homeGoldInk(colors).withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            reminderThemeLabel(l, card.theme),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: homeGoldInk(colors),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      reminderVerses(
                        card,
                        Localizations.localeOf(context).languageCode,
                      ),
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: homeGoldInk(colors),
                      ),
                    ),
                    IconButton(
                      onPressed: onRemove,
                      icon: const Icon(Icons.favorite),
                      color: homeAccentColor(colors),
                      tooltip: l.reminderRemove,
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsetsDirectional.only(end: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        card.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        hafsText(card.arabic),
                        textDirection: TextDirection.rtl,
                        textAlign: TextAlign.right,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Hafs',
                          fontSize: 22,
                          height: 1.7,
                          color: homeAccentInk(colors),
                        ),
                      ),
                      if (card.translation.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          card.translation,
                          maxLines: 4,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
