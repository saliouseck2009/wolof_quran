import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/helpers/hafs_text.dart';
import '../../utils/home_card_colors.dart';
import '../../../domain/entities/reminders/reminder_card.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'reminder_services.dart';
import 'reminder_texts.dart';
import 'reminder_widgets.dart';
import '../../widgets/app_loader.dart';

/// FunDuaList: the invocations of the Quran grouped by theme, with a
/// filter per theme.
class ReminderInvocationList extends StatefulWidget {
  const ReminderInvocationList({
    super.key,
    required this.future,
    required this.services,
  });

  final Future<List<ReminderCard>> future;
  final ReminderServices services;

  @override
  State<ReminderInvocationList> createState() => _ReminderInvocationListState();
}

class _ReminderInvocationListState extends State<ReminderInvocationList> {
  String? _theme;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final colors = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: FutureBuilder<List<ReminderCard>>(
        future: widget.future,
        builder: (context, snapshot) {
          final cards = snapshot.data;
          if (cards == null) {
            return const Center(child: AppLoader());
          }
          if (cards.isEmpty) return Center(child: Text(l.reminderEmpty));
          final byTheme = <String, List<ReminderCard>>{};
          for (final card in cards) {
            (byTheme[card.theme] ??= []).add(card);
          }
          final themes = byTheme.keys.toList()
            ..sort((a, b) => byTheme[b]!.length.compareTo(byTheme[a]!.length));
          final shown = _theme == null ? themes : [_theme!];
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 4),
                  child: Text(
                    l.reminderInvocationsTitle,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      _Filter(
                        label: l.reminderAll(cards.length),
                        selected: _theme == null,
                        onTap: () => setState(() => _theme = null),
                      ),
                      for (final theme in themes)
                        _Filter(
                          label: reminderThemeLabel(l, theme),
                          selected: _theme == theme,
                          onTap: () => setState(() => _theme = theme),
                        ),
                    ],
                  ),
                ),
              ),
              for (final theme in shown) ...[
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
                    child: Text(
                      reminderThemeLabel(l, theme),
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                SliverList.builder(
                  itemCount: byTheme[theme]!.length,
                  itemBuilder: (context, index) => _InvocationTile(
                    card: byTheme[theme]![index],
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ReminderInvocationPage(
                          cards: byTheme[theme]!,
                          initialIndex: index,
                          services: widget.services,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
              const SliverToBoxAdapter(child: SizedBox(height: 24)),
            ],
          );
        },
      ),
    );
  }
}

class _Filter extends StatelessWidget {
  const _Filter({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 8),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
      showCheckmark: false,
      selectedColor: Theme.of(context).colorScheme.primary,
      labelStyle: TextStyle(
        color: selected ? Theme.of(context).colorScheme.onPrimary : null,
        fontWeight: FontWeight.w600,
      ),
    ),
  );
}

class _InvocationTile extends StatelessWidget {
  const _InvocationTile({required this.card, required this.onTap});

  final ReminderCard card;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Material(
        color: homeCardColor(colors),
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        card.title,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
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
                        color: homeGoldInk(colors),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  hafsText(card.arabic),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontFamily: 'Hafs',
                    fontSize: 21,
                    color: homeAccentInk(colors),
                  ),
                ),
                if (card.who != null) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: homeAccentColor(colors).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        card.who!,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: homeAccentInk(colors),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// FunDuaCard: one invocation per screen, swiped to the next of its theme.
class ReminderInvocationPage extends StatefulWidget {
  const ReminderInvocationPage({
    super.key,
    required this.cards,
    required this.initialIndex,
    required this.services,
  });

  final List<ReminderCard> cards;
  final int initialIndex;
  final ReminderServices services;

  @override
  State<ReminderInvocationPage> createState() => _ReminderInvocationPageState();
}

class _ReminderInvocationPageState extends State<ReminderInvocationPage> {
  late final PageController _controller = PageController(
    initialPage: widget.initialIndex,
  );
  late int _index = widget.initialIndex;

  @override
  void dispose() {
    unawaited(widget.services.audio.stop());
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final card = widget.cards[_index];
    return Scaffold(
      backgroundColor: ReminderColors.deep,
      appBar: AppBar(
        systemOverlayStyle: SystemUiOverlayStyle.light,
        backgroundColor: ReminderColors.green,
        foregroundColor: ReminderColors.text,
        iconTheme: const IconThemeData(color: ReminderColors.text),
        titleTextStyle: const TextStyle(
          color: ReminderColors.text,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(l.reminderInvocationTitle, maxLines: 1),
            Text(
              l.reminderCounter(
                _index + 1,
                widget.cards.length,
                reminderThemeLabel(l, card.theme),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: ReminderColors.soft, fontSize: 13),
            ),
          ],
        ),
      ),
      body: DecoratedBox(
        decoration: ReminderColors.background,
        child: PageView.builder(
          controller: _controller,
          scrollDirection: Axis.vertical,
          itemCount: widget.cards.length,
          onPageChanged: (index) {
            widget.services.audio.stop();
            setState(() => _index = index);
          },
          itemBuilder: (context, index) => ReminderInvocationCard(
            card: widget.cards[index],
            services: widget.services,
          ),
        ),
      ),
    );
  }
}

/// One invocation, counted as seen after two seconds on screen.
class ReminderInvocationCard extends StatefulWidget {
  const ReminderInvocationCard({
    super.key,
    required this.card,
    required this.services,
  });

  final ReminderCard card;
  final ReminderServices services;

  @override
  State<ReminderInvocationCard> createState() => _ReminderInvocationCardState();
}

class _ReminderInvocationCardState extends State<ReminderInvocationCard> {
  Timer? _seen;

  @override
  void initState() {
    super.initState();
    _seen = Timer(
      const Duration(seconds: 2),
      () => widget.services.repository.markViewed(
        widget.card.id,
        DateTime.now(),
        kind: ReminderKind.invocation,
      ),
    );
  }

  @override
  void dispose() {
    _seen?.cancel();
    super.dispose();
  }

  void _showFullVerse(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final card = widget.card;
    final locale = Localizations.localeOf(context).languageCode;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: ReminderColors.deep,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.8,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              children: [
                Text(
                  l.reminderFullVerseTitle(reminderReference(card, locale)),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: ReminderColors.gold,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ReminderArabic(card.fullArabic ?? card.arabic, size: 24),
                if ((card.fullTranslation ?? '').isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    card.fullTranslation!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: ReminderColors.soft,
                      height: 1.5,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final card = widget.card;
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) => ReminderCardScroll(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: (constraints.maxHeight - 32).clamp(
                    0,
                    double.infinity,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ReminderChip(reminderThemeLabel(l, card.theme)),
                        if (card.who != null)
                          ReminderChip(card.who!, gold: false),
                      ],
                    ),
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
                    const SizedBox(height: 18),
                    ReminderArabic(card.arabic),
                    if (card.translation.isNotEmpty) ...[
                      const SizedBox(height: 14),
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
                    if (card.otherReferences.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        l.reminderAlsoIn(card.otherReferences.join(', ')),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: ReminderColors.soft),
                      ),
                    ],
                    if (card.isPartial) ...[
                      const SizedBox(height: 16),
                      TextButton.icon(
                        onPressed: () => _showFullVerse(context),
                        icon: const Icon(Icons.menu_book_outlined),
                        label: Text(l.reminderSeeFullVerse),
                        style: TextButton.styleFrom(
                          foregroundColor: ReminderColors.text,
                          backgroundColor: ReminderColors.round,
                          minimumSize: const Size(0, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          child: Wrap(
            alignment: WrapAlignment.spaceEvenly,
            spacing: 4,
            runSpacing: 4,
            children: [
              ReminderListenButton(
                card: card,
                services: widget.services,
                round: true,
              ),
              ReminderRoundAction(
                icon: Icons.headphones,
                label: l.reminderTafsir,
                onTap: () => openReminderTafsir(context, card, widget.services),
              ),
              ReminderKeepAction(card: card, services: widget.services),
              ReminderRoundAction(
                icon: Icons.ios_share,
                label: l.reminderShare,
                onTap: () => openReminderShare(context, card),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            6,
            20,
            12 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Text(
            l.reminderSwipeInvocation,
            textAlign: TextAlign.center,
            style: const TextStyle(color: ReminderColors.soft, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
