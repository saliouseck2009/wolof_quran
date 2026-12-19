import 'dart:async';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../../domain/entities/reminders/reminder_card.dart';
import '../../../domain/repositories/reminder_repository.dart';
import '../../../domain/repositories/quiz/quiz_rules_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../service_locator.dart';
import '../../../core/navigation/surah_detail_arguments.dart';
import '../../../data/datasources/quiz/quiz_audio_verse_source.dart';
import '../../../core/services/quiz_recitation_player.dart';

class ReminderFeedPage extends StatefulWidget {
  static const routeName = '/reminder-feed';
  const ReminderFeedPage({super.key});
  @override
  State<ReminderFeedPage> createState() => _ReminderFeedPageState();
}

class _ReminderFeedPageState extends State<ReminderFeedPage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  late final Future<List<ReminderCard>> _reminders;
  late final Future<List<ReminderCard>> _invocations;
  late final Future<bool> _invocationsEnabled;
  bool _loaded = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    final repository = locator<ReminderRepository>();
    _invocationsEnabled = locator<QuizRulesRepository>().rules().then(
      (rules) => rules.isGameEnabled('invocations'),
    );
    final date = DateTime.now().toIso8601String().substring(0, 10);
    final locale = Localizations.localeOf(context).languageCode;
    _reminders = repository.feed(
      localDate: date,
      locale: locale,
      kind: ReminderKind.reminder,
    );
    _invocations = repository.feed(
      localDate: date,
      locale: locale,
      kind: ReminderKind.invocation,
    );
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return FutureBuilder<bool>(
      future: _invocationsEnabled,
      builder: (context, snapshot) {
        final enabled = snapshot.data ?? false;
        return Scaffold(
          appBar: AppBar(
            title: Text(l.dailyReminderTitle),
            actions: [
              IconButton(
                onPressed: () =>
                    Navigator.of(context).pushNamed('/reminder-favorites'),
                icon: const Icon(Icons.favorite_border),
                tooltip: l.bookmarks,
              ),
            ],
            bottom: enabled
                ? TabBar(
                    controller: _tabs,
                    tabs: [
                      Tab(text: l.dailyReminderTitle),
                      Tab(text: l.dailyReminderInvocationsTab),
                    ],
                  )
                : null,
          ),
          body: enabled
              ? TabBarView(
                  controller: _tabs,
                  children: [
                    _Feed(future: _reminders),
                    _InvocationFeed(future: _invocations),
                  ],
                )
              : _Feed(future: _reminders),
        );
      },
    );
  }
}

class _Feed extends StatelessWidget {
  final Future<List<ReminderCard>> future;
  const _Feed({required this.future});
  @override
  Widget build(BuildContext context) => FutureBuilder<List<ReminderCard>>(
    future: future,
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.data!.isEmpty) {
        return const Center(child: Text('—'));
      }
      return PageView.builder(
        scrollDirection: Axis.vertical,
        itemCount: snapshot.data!.length,
        itemBuilder: (context, index) => _Card(card: snapshot.data![index]),
      );
    },
  );
}

class _InvocationFeed extends StatefulWidget {
  final Future<List<ReminderCard>> future;
  const _InvocationFeed({required this.future});
  @override
  State<_InvocationFeed> createState() => _InvocationFeedState();
}

class _InvocationFeedState extends State<_InvocationFeed> {
  String? _theme;
  @override
  Widget build(BuildContext context) => FutureBuilder<List<ReminderCard>>(
    future: widget.future,
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final cards = snapshot.data!;
      final themes = cards.map((card) => card.theme).toSet().toList()..sort();
      final visible = _theme == null
          ? cards
          : cards.where((card) => card.theme == _theme).toList();
      return Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('Toutes'),
                  selected: _theme == null,
                  onSelected: (_) => setState(() => _theme = null),
                ),
                ...themes.map(
                  (theme) => Padding(
                    padding: const EdgeInsets.only(left: 6),
                    child: ChoiceChip(
                      label: Text(theme),
                      selected: _theme == theme,
                      onSelected: (_) => setState(() => _theme = theme),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(child: _Feed(future: Future.value(visible))),
        ],
      );
    },
  );
}

class _Card extends StatefulWidget {
  final ReminderCard card;
  const _Card({required this.card});
  @override
  State<_Card> createState() => _CardState();
}

class _CardState extends State<_Card> {
  Timer? _timer;
  bool _kept = false;
  @override
  void initState() {
    super.initState();
    locator<ReminderRepository>().isKept(widget.card.id).then((kept) {
      if (mounted) setState(() => _kept = kept);
    });
    _timer = Timer(
      const Duration(seconds: 2),
      () => locator<ReminderRepository>().markViewed(
        widget.card.id,
        DateTime.now(),
        kind: widget.card.kind,
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Container(
    color: const Color(0xFF00695F),
    padding: const EdgeInsets.fromLTRB(28, 36, 72, 28),
    child: SingleChildScrollView(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Chip(label: Text(widget.card.theme)),
          const SizedBox(height: 16),
          Text(
            widget.card.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 28),
          Text(
            widget.card.arabic,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: const TextStyle(
              color: Color(0xFFF2D27A),
              fontSize: 27,
              height: 1.7,
            ),
          ),
          const SizedBox(height: 20),
          if (widget.card.translation.isNotEmpty)
            Text(
              widget.card.translation,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                height: 1.5,
              ),
            ),
          const SizedBox(height: 18),
          Text(
            '${widget.card.surah}:${widget.card.startAyah}-${widget.card.endAyah}',
            style: const TextStyle(
              color: Color(0xFFF2D27A),
              fontWeight: FontWeight.w700,
            ),
          ),
          if (widget.card.who != null && widget.card.who!.isNotEmpty)
            Text(
              widget.card.who!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                onPressed: () => Navigator.of(
                  context,
                ).pushNamed('/reminder-tafsir', arguments: widget.card),
                icon: const Icon(Icons.headphones, color: Color(0xFFF2D27A)),
                tooltip: AppLocalizations.of(context)!.tafsirAudioSourceTitle,
              ),
              IconButton(
                onPressed: () async {
                  final files = await locator<QuizAudioVerseSource>().excerpt(
                    widget.card.surah,
                    widget.card.startAyah,
                    widget.card.endAyah,
                  );
                  if (files != null && context.mounted) {
                    await locator<QuizRecitationPlayer>().playFiles(
                      files.map((file) => file.path).toList(),
                    );
                  }
                },
                icon: const Icon(Icons.play_arrow, color: Color(0xFFF2D27A)),
                tooltip: AppLocalizations.of(context)!.listenAction,
              ),
              IconButton(
                onPressed: () async {
                  setState(() => _kept = !_kept);
                  await locator<ReminderRepository>().setKept(
                    widget.card.id,
                    _kept ? DateTime.now() : null,
                    kind: widget.card.kind,
                  );
                },
                icon: Icon(
                  _kept ? Icons.favorite : Icons.favorite_border,
                  color: const Color(0xFFF2D27A),
                ),
                tooltip: _kept
                    ? AppLocalizations.of(context)!.bookmarked
                    : AppLocalizations.of(context)!.bookmark,
              ),
              IconButton(
                onPressed: () => Share.share(
                  '${widget.card.title}\n${widget.card.translation}\n${widget.card.surah}:${widget.card.startAyah}-${widget.card.endAyah}',
                ),
                icon: const Icon(Icons.share, color: Colors.white),
                tooltip: AppLocalizations.of(context)!.shareAyah,
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pushNamed(
                  '/surah-detail',
                  arguments: SurahDetailArguments(
                    surahNumber: widget.card.surah,
                    initialAyahNumber: widget.card.startAyah,
                  ),
                ),
                icon: const Icon(Icons.menu_book, color: Colors.white),
                tooltip: AppLocalizations.of(context)!.openSurah,
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
