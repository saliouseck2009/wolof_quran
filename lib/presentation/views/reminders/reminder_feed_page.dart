import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../domain/entities/reminders/reminder_card.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'reminder_favorites_page.dart';
import 'reminder_invocations.dart';
import 'reminder_services.dart';
import 'reminder_texts.dart';
import 'reminder_widgets.dart';

/// FunRappelFeed: one reminder per screen, swiped upwards; the Invocations
/// tab when its rule is on. Opened from the home entry on the daily
/// reminder, or from My reminders on a kept card ([startCardId]).
class ReminderFeedPage extends StatefulWidget {
  static const routeName = '/reminder-feed';

  const ReminderFeedPage({super.key, this.startCardId, this.services});

  final String? startCardId;
  final ReminderServices? services;

  @override
  State<ReminderFeedPage> createState() => _ReminderFeedPageState();
}

class _ReminderFeedPageState extends State<ReminderFeedPage> {
  late final ReminderServices _services =
      widget.services ?? ReminderServices.registered;
  Future<List<ReminderCard>>? _reminders;
  Future<List<ReminderCard>>? _invocations;
  late final Future<bool> _invocationsEnabled = _services.rules.rules().then(
    (rules) => rules.isGameEnabled('invocations'),
  );
  var _tab = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_reminders != null) return;
    final locale = Localizations.localeOf(context).languageCode;
    final today = _services.today();
    _reminders = _services.repository.feed(
      localDate: today,
      locale: locale,
      kind: ReminderKind.reminder,
    );
    _invocations = _services.repository.feed(
      localDate: today,
      locale: locale,
      kind: ReminderKind.invocation,
    );
  }

  @override
  void dispose() {
    unawaited(_services.audio.stop());
    super.dispose();
  }

  Future<void> _select(int tab) async {
    if (tab == _tab) return;
    await _services.audio.stop();
    if (mounted) setState(() => _tab = tab);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: ReminderColors.deep,
        body: DecoratedBox(
          decoration: ReminderColors.background,
          child: SafeArea(
            bottom: false,
            child: FutureBuilder<bool>(
              future: _invocationsEnabled,
              builder: (context, snapshot) {
                final invocations = snapshot.data ?? false;
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        4,
                        4,
                        12,
                        4,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).maybePop(),
                            icon: const Icon(Icons.close),
                            color: ReminderColors.text,
                            tooltip: l.reminderClose,
                          ),
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  _Tab(
                                    label: l.reminderTabReminders,
                                    selected: _tab == 0,
                                    onTap: () => _select(0),
                                  ),
                                  if (invocations)
                                    _Tab(
                                      label: l.dailyReminderInvocationsTab,
                                      selected: _tab == 1,
                                      onTap: () => _select(1),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          IconButton.filled(
                            onPressed: () async {
                              await _services.audio.stop();
                              if (!context.mounted) return;
                              await Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ReminderFavoritesPage(
                                    services: _services,
                                  ),
                                ),
                              );
                            },
                            icon: const Icon(Icons.favorite_border),
                            color: ReminderColors.text,
                            style: IconButton.styleFrom(
                              backgroundColor: ReminderColors.round,
                            ),
                            tooltip: l.reminderMine,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: _tab == 1 && invocations
                          ? ReminderInvocationList(
                              future: _invocations!,
                              services: _services,
                            )
                          : _ReminderPager(
                              future: _reminders!,
                              startCardId: widget.startCardId,
                              services: _services,
                            ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        constraints: const BoxConstraints(minHeight: 44),
        padding: const EdgeInsets.symmetric(horizontal: 10),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: selected ? ReminderColors.text : ReminderColors.soft,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              height: 3,
              width: 28,
              decoration: BoxDecoration(
                color: selected ? ReminderColors.gold : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReminderPager extends StatefulWidget {
  const _ReminderPager({
    required this.future,
    required this.startCardId,
    required this.services,
  });

  final Future<List<ReminderCard>> future;
  final String? startCardId;
  final ReminderServices services;

  @override
  State<_ReminderPager> createState() => _ReminderPagerState();
}

class _ReminderPagerState extends State<_ReminderPager> {
  PageController? _controller;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return FutureBuilder<List<ReminderCard>>(
      future: widget.future,
      builder: (context, snapshot) {
        final cards = snapshot.data;
        if (cards == null) {
          return const Center(
            child: CircularProgressIndicator(color: ReminderColors.gold),
          );
        }
        if (cards.isEmpty) {
          return Center(
            child: Text(
              l.reminderEmpty,
              style: const TextStyle(color: ReminderColors.text),
            ),
          );
        }
        _controller ??= PageController(
          initialPage: widget.startCardId == null
              ? 0
              : cards
                    .indexWhere((card) => card.id == widget.startCardId)
                    .clamp(0, cards.length - 1),
        );
        return PageView.builder(
          controller: _controller,
          scrollDirection: Axis.vertical,
          itemCount: cards.length,
          onPageChanged: (_) => widget.services.audio.stop(),
          itemBuilder: (context, index) => ReminderFeedCard(
            card: cards[index],
            next: index + 1 < cards.length ? cards[index + 1] : null,
            services: widget.services,
          ),
        );
      },
    );
  }
}

/// One reminder of the feed, counted as seen after two seconds on screen.
class ReminderFeedCard extends StatefulWidget {
  const ReminderFeedCard({
    super.key,
    required this.card,
    required this.next,
    required this.services,
  });

  final ReminderCard card;
  final ReminderCard? next;
  final ReminderServices services;

  @override
  State<ReminderFeedCard> createState() => _ReminderFeedCardState();
}

class _ReminderFeedCardState extends State<ReminderFeedCard> {
  Timer? _seen;

  @override
  void initState() {
    super.initState();
    _seen = Timer(
      const Duration(seconds: 2),
      () => widget.services.repository.markViewed(
        widget.card.id,
        DateTime.now(),
        kind: widget.card.kind,
      ),
    );
  }

  @override
  void dispose() {
    _seen?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final card = widget.card;
    final next = widget.next;
    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => ReminderCardScroll(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      24,
                      12,
                      8,
                      12,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: (constraints.maxHeight - 24).clamp(
                          0,
                          double.infinity,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ReminderChip(reminderThemeLabel(l, card.theme)),
                          const SizedBox(height: 14),
                          Text(
                            card.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: ReminderColors.text,
                              fontSize: 23,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 20),
                          ReminderArabic(card.arabic),
                          if (card.translation.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Text(
                              card.translation,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: ReminderColors.soft,
                                fontSize: 16,
                                height: 1.55,
                              ),
                            ),
                          ],
                          if (card.context != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              card.context!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: ReminderColors.soft,
                                fontSize: 13.5,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                          const SizedBox(height: 14),
                          Text(
                            reminderReference(card, locale).toUpperCase(),
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: ReminderColors.gold,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SingleChildScrollView(
                padding: const EdgeInsetsDirectional.only(end: 8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ReminderKeepAction(card: card, services: widget.services),
                    const SizedBox(height: 10),
                    ReminderRoundAction(
                      icon: Icons.ios_share,
                      label: l.reminderShare,
                      onTap: () => openReminderShare(context, card),
                    ),
                    const SizedBox(height: 10),
                    ReminderRoundAction(
                      icon: Icons.menu_book_outlined,
                      label: l.reminderQuran,
                      onTap: () => openReminderInQuran(context, card),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: ReminderListenButton(
                  card: card,
                  services: widget.services,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  onPressed: () =>
                      openReminderTafsir(context, card, widget.services),
                  icon: const Icon(Icons.headphones),
                  // Large text shrinks to the button rather than being cut.
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(l.reminderTafsir),
                  ),
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    backgroundColor: ReminderColors.round,
                    foregroundColor: ReminderColors.text,
                    minimumSize: const Size(0, 52),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(
            20,
            10,
            20,
            10 + MediaQuery.paddingOf(context).bottom,
          ),
          decoration: const BoxDecoration(
            color: Color(0x1FFFFFFF),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Text(
            next == null
                ? l.reminderLastHint
                : l.reminderNextHint(
                    reminderThemeLabel(l, next.theme),
                    reminderReference(next, locale),
                  ),
            textAlign: TextAlign.center,
            style: const TextStyle(color: ReminderColors.soft, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
