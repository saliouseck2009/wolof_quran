import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/navigation/quiz_page_route.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/quiz_config.dart';
import '../../../domain/entities/practice/practice_summary.dart';
import '../../../domain/entities/quiz/quiz_features.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/mastery_usecases.dart';
import '../../../domain/usecases/quiz/prayer_goal_usecases.dart';
import '../../../domain/usecases/quiz/quiz_home_usecase.dart';
import '../../../domain/usecases/quiz/recit_overview_usecase.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../widgets/quiz/arabic_name.dart';
import '../../widgets/quiz/quiz_loader.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/quiz_status_bar.dart';
import '../../widgets/quiz/badge_widgets.dart';
import '../../widgets/quiz/quiz_emblem.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_problem.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'daily_question_page.dart';
import 'after_listening_pages.dart';
import 'challenge_page.dart';
import 'collection_page.dart';
import 'duel_page.dart';
import 'mastery_page.dart';
import 'mastery_texts.dart';
import 'numbers_texts.dart';
import 'memorisation_page.dart';
import 'performance_achievements_page.dart';
import 'performance_page.dart';
import 'prayer_goal_page.dart';
import 'devine_page.dart';
import 'quick_round_page.dart';
import 'quiz_counted_texts.dart';
import 'quiz_prototype_page.dart';
import 'quiz_settings_page.dart';
import 'quiz_day_format.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';
import 'recits_page.dart';
import 'revision_page.dart';

/// The quiz home: FunHubNew (first visit), FunHub (question of the day to
/// play) or FunHubFait (played). Its state is computed again on the way
/// back from a game, when the app comes back and at local midnight.
class QuizHomePage extends StatefulWidget {
  static const String routeName = '/quiz-accueil';

  final QuizServices? services;

  const QuizHomePage({super.key, this.services});

  @override
  State<QuizHomePage> createState() => _QuizHomePageState();
}

class _QuizHomePageState extends State<QuizHomePage> with ReloadOnReturn {
  late final QuizServices _services =
      widget.services ?? QuizServices.registered;
  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;
  bool _opened = false;
  bool _announcing = false;
  Future<(QuizHome, QuizTexts)>? _future;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _reload);
    _reload();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _midnight?.cancel();
    super.dispose();
  }

  void _reload() {
    if (!mounted) return;
    setState(() {
      _future = _load();
    });
    unawaited(_announceBadges(_future!));
    _scheduleMidnight();
    unawaited(_services.syncReminder());
  }

  Future<(QuizHome, QuizTexts)> _load() async {
    if (!_opened) {
      // Only now: later, a challenge may be on screen over this page.
      _opened = true;
      await _services.challenge?.finish.open();
    }
    return (
      await _services.quizHome(),
      await _services.textsRepository.texts(),
    );
  }

  /// Shows the badges earned since the last time, once the home is on
  /// screen: never over a game.
  Future<void> _announceBadges(Future<Object?> home) async {
    final badges = _services.performance?.badges;
    if (badges == null || _announcing) return;
    _announcing = true;
    try {
      await home;
      final earned = await badges.toAnnounce();
      if (earned.isEmpty) return;
      final texts = await _services.textsRepository.texts();
      final rules = await _services.rules.rules();
      if (!mounted || ModalRoute.isCurrentOf(context) == false) return;
      await badges.markAnnounced(earned);
      if (!mounted) return;
      final see = await showBadgeSheet(
        context,
        badges: earned,
        texts: texts,
        rules: rules.badges,
      );
      if (see && mounted) {
        await _open(PerformanceAchievementsPage.routeName);
      }
    } catch (e) {
      // The home never fails because of a badge: it waits for next time.
      debugPrint('Quiz home: badges not announced — $e');
    } finally {
      _announcing = false;
    }
  }

  /// The question of the day changes at local midnight.
  void _scheduleMidnight() {
    _midnight?.cancel();
    final now = _services.clock.now();
    final next = DateTime(now.year, now.month, now.day + 1, 0, 0, 5);
    _midnight = Timer(next.difference(now), _reload);
  }

  @override
  void onReturn() => _reload();

  Future<void> _open(String route, [Object? arguments]) =>
      Navigator.of(context).pushNamed(route, arguments: arguments);

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return FutureBuilder<(QuizHome, QuizTexts)>(
      future: _future,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (data == null) {
          return Scaffold(
            backgroundColor: c.listBackground,
            appBar: AppBar(
              backgroundColor: c.greenDark,
              foregroundColor: Colors.white,
              iconTheme: const IconThemeData(color: Colors.white),
            ),
            body: Center(
              child: snapshot.hasError
                  ? QuizProblem(error: snapshot.error, onRetry: _reload)
                  : const QuizLoader(),
            ),
          );
        }
        final (home, texts) = data;
        return QuizStage(
          child: _HomeView(home: home, texts: texts, open: _open),
        );
      },
    );
  }
}

class _HomeView extends StatelessWidget {
  final QuizHome home;
  final QuizTexts texts;
  final Future<void> Function(String route, [Object? arguments]) open;

  const _HomeView({
    required this.home,
    required this.texts,
    required this.open,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final first = home.state == QuizHomeState.firstVisit;
    final features = home.features;
    final prayer = switch (home.prayer) {
      null => null,
      final goal => QuizStep(
        order: 2,
        child: _PrayerTile(
          goal: goal,
          texts: texts,
          onTap: () => open(PrayerGoalPage.routeName),
        ),
      ),
    };
    // First during Ramadan, under the stories the rest of the year.
    final season = ramadanDaysLeft(context) != null;
    return Scaffold(
      backgroundColor: c.listBackground,
      body: QuizStatusBar(
        color: c.greenDark,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _Header(home: home, texts: texts, open: open),
            QuizColumn(
              maxWidth: QuizLayout.cards,
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (AppLocalizations.of(context) case final app?
                      when app.localeName != texts.language)
                    _LanguageNotice(app),
                  if (first)
                    QuizStep(order: 1, child: _Welcome(texts: texts))
                  else
                    QuizStep(
                      order: 1,
                      child: _WeekLine(
                        home: home,
                        texts: texts,
                        onWeek: () => open(PerformancePage.routeName),
                        onRevision: features.isAvailable(QuizFeature.revision)
                            ? () => open(RevisionPage.routeName)
                            : null,
                      ),
                    ),
                  const SizedBox(height: 18),
                  QuizStep(
                    order: 2,
                    child: Text(
                      texts.of(QuizTextKeys.accueilChoisisTonJeu),
                      style: QuizTextStyles.poppins(
                        size: 20,
                        weight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (prayer != null && season) ...[
                    prayer,
                    const SizedBox(height: QuizCardGrid.gap),
                  ],
                  if (features.isAvailable(QuizFeature.recits))
                    QuizStep(
                      order: 2,
                      child: _RecitsTile(
                        recits: home.recits,
                        texts: texts,
                        onTap: () => open(RecitsPage.routeName),
                      ),
                    ),
                  if (prayer != null && !season) ...[
                    const SizedBox(height: QuizCardGrid.gap),
                    prayer,
                  ],
                  const SizedBox(height: QuizCardGrid.gap),
                  QuizCardGrid(
                    children: [
                      for (final (i, card) in [
                        if (home.mastery case final mastery?)
                          QuizGameCard(
                            key: const ValueKey('home-maitrise'),
                            icon: Icons.workspace_premium_rounded,
                            title: texts.of(QuizTextKeys.maitriseTuileTitre),
                            subtitle: switch (mastery) {
                              MasteryProgress(:final current?) =>
                                masteryTileText(texts, current),
                              MasteryProgress(:final suggestedName?) =>
                                texts.of(QuizTextKeys.maitriseTuileDebut, {
                                  'sourate': suggestedName,
                                }),
                              _ => texts.of(QuizTextKeys.maitriseTuileFini),
                            },
                            onTap: () => open(
                              MasteryPage.routeName,
                              SurahCardArguments(
                                mastery.current?.surah ??
                                    mastery.suggested ??
                                    mastery.started.first.surah,
                              ),
                            ),
                          ),
                        if (features.isAvailable(QuizFeature.afterListening))
                          AfterListeningTile(texts: texts, open: open),
                        if (features.isAvailable(QuizFeature.quickRound))
                          QuizGameCard(
                            key: const ValueKey('home-quick-round'),
                            icon: Icons.bolt_rounded,
                            title: texts.of(QuizTextKeys.jeuxMancheRapideTitre),
                            subtitle: texts.of(
                              QuizTextKeys.jeuxMancheRapideSousTitre,
                            ),
                            onTap: () => open(QuickRoundPage.routeName),
                          ),
                        if (features.isAvailable(QuizFeature.guessSurah))
                          QuizGameCard(
                            key: const ValueKey('home-devine'),
                            icon: Icons.headphones_rounded,
                            title: texts.of(QuizTextKeys.devineTitre),
                            subtitle: texts.of(QuizTextKeys.devineChoisirMode),
                            onTap: () => open(DevinePage.routeName),
                          ),
                        if (home.challengeRecord case final record?)
                          QuizGameCard(
                            key: const ValueKey('home-defi'),
                            icon: Icons.favorite_rounded,
                            title: texts.of(QuizTextKeys.jeuxDefiTitre),
                            subtitle: record > 0
                                ? texts.of(QuizTextKeys.defiTuileRecord, {
                                    'n': record,
                                  })
                                : texts.of(QuizTextKeys.jeuxDefiSousTitre),
                            onTap: () => open(ChallengePage.routeName),
                          ),
                        if (home.duel)
                          QuizGameCard(
                            key: const ValueKey('home-duel'),
                            icon: Icons.people_alt_rounded,
                            title: texts.of(QuizTextKeys.jeuxDuelTitre),
                            subtitle: texts.of(QuizTextKeys.jeuxDuelSousTitre),
                            onTap: () => open(DuelPage.routeName),
                          ),
                        if (home.collection case final collection?)
                          QuizGameCard(
                            key: const ValueKey('home-collection'),
                            icon: Icons.grid_view_rounded,
                            title: texts.of(QuizTextKeys.jeuxCollectionTitre),
                            subtitle: collection.toConfirm > 0
                                ? numbersToConfirmText(
                                    texts,
                                    collection.toConfirm,
                                  )
                                : '${texts.of(QuizTextKeys.jeuxCollectionSousTitre)} · '
                                      '${texts.of(QuizTextKeys.collectionTuileCompte, {'n': collection.completedCount, 'total': collection.total})}',
                            onTap: () => open(CollectionPage.routeName),
                          ),
                        if (features.isAvailable(QuizFeature.memorisation))
                          QuizGameCard(
                            key: const ValueKey('home-memorisation'),
                            icon: Icons.menu_book_rounded,
                            title: texts.of(QuizTextKeys.memorisationTitre),
                            subtitle: switch (home.memorisation) {
                              (final zone, final success, final names) =>
                                texts.of(QuizTextKeys.memorisationTuileZone, {
                                  'zone': memoZoneName(zone, names, texts),
                                  'p': success.percent,
                                }),
                              null => texts.of(
                                QuizTextKeys.memorisationTuileTexte,
                              ),
                            },
                            onTap: () => open(MemorisationPage.routeName),
                          ),
                      ].indexed)
                        QuizStep(order: 3 + i, child: card),
                    ],
                  ),
                  if (kDebugMode || quizPrototypeEnabled) ...[
                    const SizedBox(height: 24),
                    TextButton(
                      key: const ValueKey('quiz-debug-tools'),
                      onPressed: () => open(QuizPrototypePage.routeName),
                      child: const Text('Debug tools (prototype page)'),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Says why the quiz is not in the language of the app: that language is
/// not open yet.
class _LanguageNotice extends StatelessWidget {
  final AppLocalizations app;

  const _LanguageNotice(this.app);

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Padding(
      key: const ValueKey('quiz-language-notice'),
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Icon(Icons.translate_rounded, size: 18, color: c.inkSecondary),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              app.quizLanguageNotice,
              textDirection: app.localeName == 'ar'
                  ? TextDirection.rtl
                  : TextDirection.ltr,
              style: QuizTextStyles.poppins(size: 13, color: c.inkSecondary),
            ),
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final QuizHome home;
  final QuizTexts texts;
  final Future<void> Function(String route, [Object? arguments]) open;

  const _Header({required this.home, required this.texts, required this.open});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final first = home.state == QuizHomeState.firstVisit;
    final days = home.practice.currentStreak;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.greenDark, c.greenHeader],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: QuizColumn(
          maxWidth: QuizLayout.cards,
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: Icon(
                      Icons.chevron_left_rounded,
                      color: c.onFill,
                      size: 28,
                    ),
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).backButtonTooltip,
                  ),
                  Expanded(
                    child: Text(
                      texts.of(QuizTextKeys.accueilTitre),
                      style: QuizTextStyles.poppins(
                        size: 22,
                        weight: FontWeight.w700,
                        color: c.onFill,
                      ),
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('quiz-settings'),
                    onPressed: () => open(QuizSettingsPage.routeName),
                    icon: Icon(Icons.settings_outlined, color: c.onFill),
                    tooltip: texts.of(QuizTextKeys.reglagesTitre),
                  ),
                  Semantics(
                    button: true,
                    child: GestureDetector(
                      key: const ValueKey('home-performance'),
                      behavior: HitTestBehavior.opaque,
                      onTap: () => open(PerformancePage.routeName),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 150),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Container(
                              key: const ValueKey('quiz-days'),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: c.onFill.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.local_fire_department_rounded,
                                    size: 18,
                                    color: c.gold,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    first || days == 0
                                        ? texts.of(QuizTextKeys.accueilJour1)
                                        : daysText(texts, days),
                                    style: QuizTextStyles.poppins(
                                      weight: FontWeight.w700,
                                      color: c.onFill,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              if (home.features.isAvailable(QuizFeature.dailyQuestion)) ...[
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: QuizStep(
                    order: 0,
                    child: _DailyCard(
                      home: home,
                      texts: texts,
                      onTap: () => open(DailyQuestionPage.routeName),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The gold card of the question of the day, or its « faite » state.
class _DailyCard extends StatelessWidget {
  final QuizHome home;
  final QuizTexts texts;
  final VoidCallback onTap;

  const _DailyCard({
    required this.home,
    required this.texts,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final done = home.state == QuizHomeState.dailyDone;
    final label = switch (home.state) {
      QuizHomeState.firstVisit => texts.of(
        QuizTextKeys.accueilQdjLabelPremiere,
      ),
      QuizHomeState.dailyToPlay => texts.of(QuizTextKeys.accueilQdjLabel),
      QuizHomeState.dailyDone => texts.of(QuizTextKeys.accueilQdjFaiteLabel),
    };
    final title = done
        ? texts.of(
            home.dailyOutcome?.isCorrect ?? false
                ? QuizTextKeys.accueilQdjFaiteTitre
                : QuizTextKeys.accueilQdjFaiteTitreErreur,
          )
        : home.dailyQuestionText;
    return Semantics(
      button: true,
      child: GestureDetector(
        key: const ValueKey('daily-card'),
        onTap: () => QuizPageRoute.openFrom(context, onTap),
        child: Container(
          padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
          decoration: BoxDecoration(
            gradient: done
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [c.gold, c.goldDeep],
                  ),
            color: done ? c.hintBackground : null,
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: done ? c.hintBorder : c.goldShadow,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            children: [
              QuizEmblem(
                icon: Icons.quiz_rounded,
                size: 52,
                background: done ? c.halo : c.hintBackground,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      frenchSpaces(label),
                      style: QuizTextStyles.poppins(
                        size: 11.5,
                        weight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: done ? c.onSuccess : c.goldInk,
                      ),
                    ),
                    Text(
                      frenchSpaces(title),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: QuizTextStyles.poppins(
                        weight: FontWeight.w700,
                        height: 1.3,
                        color: done ? c.brownInk : c.goldInk,
                      ),
                    ),
                    if (done)
                      Text(
                        texts.of(QuizTextKeys.accueilQdjFaiteSousTitre),
                        style: QuizTextStyles.poppins(
                          size: 12.5,
                          color: c.onHint,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: done ? c.success : c.goldInk,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  done ? Icons.check_rounded : Icons.play_arrow_rounded,
                  color: done ? c.onFill : c.gold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Welcome extends StatelessWidget {
  final QuizTexts texts;

  const _Welcome({required this.texts});

  @override
  Widget build(BuildContext context) =>
      QuizMessageCard(text: texts.of(QuizTextKeys.messagesBienvenue));
}

/// The 7 days of the week and « N à revoir ».
class _WeekLine extends StatelessWidget {
  final QuizHome home;
  final QuizTexts texts;
  final VoidCallback onWeek;
  final VoidCallback? onRevision;

  const _WeekLine({
    required this.home,
    required this.texts,
    required this.onWeek,
    required this.onRevision,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final due = home.dueReviews;
    final letters = quizWeekLetters(texts.language);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Semantics(
              button: true,
              label: texts.of(QuizTextKeys.performancesTitre),
              excludeSemantics: true,
              onTap: onWeek,
              child: GestureDetector(
                key: const ValueKey('home-week'),
                behavior: HitTestBehavior.opaque,
                onTap: onWeek,
                // The seven days stay on one line, smaller if they must.
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 5,
                    children: [
                      for (var i = 0; i < 7; i++)
                        _DayDot(
                          status: home.practice.week[i],
                          letter: letters[i],
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: onRevision != null,
            child: GestureDetector(
              key: const ValueKey('home-revision'),
              onTap: onRevision,
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: due == 0 ? c.successBackground : c.revisionBand,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$due',
                      style: QuizTextStyles.poppins(
                        weight: FontWeight.w800,
                        color: due == 0 ? c.onSuccess : c.onHint,
                      ),
                    ),
                    Text(
                      texts.of(QuizTextKeys.accueilARevoir),
                      style: QuizTextStyles.poppins(
                        size: 11,
                        weight: FontWeight.w700,
                        color: due == 0 ? c.onSuccess : c.onHint,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DayDot extends StatelessWidget {
  final PracticeDayStatus status;
  final String letter;

  const _DayDot({required this.status, required this.letter});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final (
      Color fill,
      Color border,
      IconData? icon,
      Color iconColor,
    ) = switch (status) {
      PracticeDayStatus.done => (
        c.streakBackground,
        c.streak,
        Icons.local_fire_department_rounded,
        c.streakStroke,
      ),
      PracticeDayStatus.grace => (
        c.greenLight,
        c.green,
        Icons.shield_outlined,
        c.green,
      ),
      PracticeDayStatus.today => (
        c.streakStroke,
        c.streakStroke,
        null,
        c.onFill,
      ),
      PracticeDayStatus.missed => (c.dayEmpty, c.border, null, c.inkMuted),
      PracticeDayStatus.upcoming => (c.dayEmpty, c.border, null, c.inkMuted),
    };
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: fill,
            shape: BoxShape.circle,
            border: Border.all(color: border, width: 2),
          ),
          child: icon == null ? null : Icon(icon, size: 14, color: iconColor),
        ),
        const SizedBox(height: 3),
        Text(
          letter,
          style: QuizTextStyles.poppins(
            size: 10.5,
            weight: FontWeight.w600,
            color: c.inkSecondary,
          ),
        ),
      ],
    );
  }
}

class _RecitsTile extends StatelessWidget {
  final RecitsList recits;
  final QuizTexts texts;
  final VoidCallback onTap;

  const _RecitsTile({
    required this.recits,
    required this.texts,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final current = recits.inProgress;
    // No story in progress: the first one not finished yet.
    final nextUnfinished = recits.recits
        .where((r) => r.finishedCount < r.manches.length)
        .firstOrNull;
    final started = recits.recits.any((r) => r.finishedCount > 0);
    final main =
        current?.recit ?? nextUnfinished?.recit ?? recits.recits.first.recit;
    final index = recits.recits.indexWhere((r) => r.recit.id == main.id);
    final following = [
      for (final overview in recits.recits.skip(index + 1).take(2))
        overview.recit.nameAr,
    ];
    final progress = current == null || current.manches.isEmpty
        ? 0.0
        : current.finishedCount / current.manches.length;
    return _WideTile(
      key: const ValueKey('home-recits'),
      color: c.storyTile,
      ink: c.green,
      badge: texts.of(QuizTextKeys.accueilRecitsBadge, {
        'n': recits.recits.length,
      }),
      title: texts.of(QuizTextKeys.jeuxRecitsTitre),
      subtitle: current == null
          ? started && nextUnfinished != null
                ? texts.of(QuizTextKeys.accueilRecitsSousTitreSuivant, {
                    'prophete': nextUnfinished.recit.character,
                  })
                : texts.of(QuizTextKeys.accueilRecitsSousTitreDebut)
          : texts.of(QuizTextKeys.accueilRecitsSousTitreEnCours, {
              'prophete': current.recit.character,
              'm': current.next.manche.number,
              'total': current.manches.length,
            }),
      progress: progress,
      onTap: onTap,
      emblem: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: ArabicName(
              main.nameAr,
              size: 26,
              color: c.green,
              stacked: true,
              height: 1.2,
            ),
          ),
          ArabicName(
            following.join(' · '),
            size: 14,
            color: c.onGold,
            height: 1.2,
          ),
        ],
      ),
    );
  }
}

/// « Comprendre ma prière »: what waits in it, or how to start.
class _PrayerTile extends StatelessWidget {
  final PrayerGoal goal;
  final QuizTexts texts;
  final VoidCallback onTap;

  const _PrayerTile({
    required this.goal,
    required this.texts,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return _WideTile(
      key: const ValueKey('home-prayer'),
      color: c.halo,
      ink: c.onGold,
      badge: texts.of(QuizTextKeys.collectionTuileCompte, {
        'n': goal.earned,
        'total': goal.total,
      }),
      title: texts.of(QuizTextKeys.maPriereTitre),
      subtitle: switch (goal.next) {
        final next? when goal.started => masteryTileText(texts, next),
        _ => texts.of(
          goal.isComplete
              ? QuizTextKeys.maPriereTuileFini
              : QuizTextKeys.maPriereSousTitre,
        ),
      },
      progress: goal.confirmed / goal.verses,
      onTap: onTap,
      emblem: Icon(prayerGoalIcon, size: 48, color: c.goldStroke),
    );
  }
}

/// A card as wide as the page: its emblem, a badge, its name, a line and a
/// progress bar.
class _WideTile extends StatelessWidget {
  final Color color;

  /// The title, the badge and the bar.
  final Color ink;
  final Widget emblem;
  final String badge;
  final String title;
  final String subtitle;
  final double progress;
  final VoidCallback onTap;

  const _WideTile({
    super.key,
    required this.color,
    required this.ink,
    required this.emblem,
    required this.badge,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: () => QuizPageRoute.openFrom(context, onTap),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: ink.withValues(alpha: 0.2),
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 96,
                height: 96,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: emblem,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        badge,
                        style: QuizTextStyles.poppins(
                          size: 11,
                          weight: FontWeight.w700,
                          color: ink,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      title,
                      style: QuizTextStyles.poppins(
                        size: 19,
                        weight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: QuizTextStyles.poppins(size: 13, color: c.inkBody),
                    ),
                    const SizedBox(height: 6),
                    QuizBar(
                      value: progress,
                      height: 8,
                      color: ink,
                      track: c.surface,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
