import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/navigation/quiz_page_route.dart';
import '../../../core/navigation/surah_detail_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_features.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/collection_usecases.dart';
import '../../../domain/usecases/quiz/mastery_usecases.dart';
import '../../widgets/quiz/mastery_widgets.dart';
import '../../widgets/quiz/quiz_status_bar.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'collection_game_page.dart';
import 'mastery_page.dart';
import 'mastery_texts.dart';
import 'medal_pages.dart';
import 'numbers_discover_page.dart';
import 'numbers_game_page.dart';
import 'numbers_texts.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

enum _CollectionFilter { all, inProgress, juzAmma, toDiscover }

/// FunColl and FunCollVide: the 114 surahs, won one by one with their
/// numbers, and what to do next.
class CollectionPage extends StatefulWidget {
  static const String routeName = '/quiz-collection';

  const CollectionPage({super.key, this.services});

  final QuizServices? services;

  @override
  State<CollectionPage> createState() => _CollectionPageState();
}

class _CollectionPageState extends State<CollectionPage> {
  _CollectionFilter _filter = _CollectionFilter.all;

  @override
  Widget build(BuildContext context) {
    final services = widget.services ?? QuizServices.registered;
    return QuizLoading<(SurahCollection, QuizTexts, bool, int, bool)>(
      load: () async => (
        (await services.collection!())!,
        await services.textsRepository.texts(),
        await services.startCollection!.hasTraining(),
        (await services.rules.rules()).mastery.numberGroup,
        QuizFeatures(
          await services.rules.rules(),
        ).isAvailable(QuizFeature.mastery),
      ),
      reloadOnReturn: true,
      builder: (context, value, _) {
        final c = QuizColors.of(context);
        final (collection, texts, resumes, group, showMedals) = value;
        final next = numbersNextRoute(collection);
        void open(String route, [Object? arguments]) =>
            Navigator.of(context).pushNamed(route, arguments: arguments);

        final shown = [
          for (final surah in collection.surahs)
            if (switch (_filter) {
              _CollectionFilter.all => true,
              _CollectionFilter.inProgress =>
                surah.state == SurahCollectionState.inProgress,
              _CollectionFilter.juzAmma => surah.surah >= 78,
              _CollectionFilter.toDiscover =>
                surah.state == SurahCollectionState.toDiscover,
            })
              surah,
        ];
        return Scaffold(
          backgroundColor: c.background,
          body: QuizStatusBar(
            color: c.greenDark,
            child: Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: _Header(
                          collection: collection,
                          texts: texts,
                          showMedals: showMedals,
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: collection.isEmpty
                            ? _HowTo(texts: texts, group: group)
                            : _Message(collection: collection, texts: texts),
                      ),
                      SliverToBoxAdapter(child: _filters(texts, c)),
                      SliverToBoxAdapter(child: _Legend(texts: texts)),
                      if (shown.isEmpty)
                        SliverToBoxAdapter(
                          child: QuizColumn(
                            maxWidth: QuizLayout.cards,
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              texts.of(QuizTextKeys.collectionFiltreVide),
                              textAlign: TextAlign.center,
                              style: QuizTextStyles.poppins(
                                size: 14,
                                color: c.inkSecondary,
                              ),
                            ),
                          ),
                        )
                      else
                        SliverPadding(
                          padding: QuizLayout.padding(
                            context,
                            const EdgeInsets.fromLTRB(16, 4, 16, 16),
                            maxWidth: QuizLayout.cards,
                            safeSides: true,
                          ),
                          sliver: SliverGrid.builder(
                            gridDelegate:
                                const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 54,
                                  mainAxisSpacing: 6,
                                  crossAxisSpacing: 6,
                                ),
                            itemCount: shown.length,
                            itemBuilder: (context, i) => SurahCell(
                              surah: shown[i],
                              texts: texts,
                              onTap: () => open(
                                SurahCardPage.routeName,
                                SurahCardArguments(shown[i].surah),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: QuizColumn(
                    maxWidth: QuizLayout.cards,
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (next != null)
                          QuizPrimaryButton(
                            key: const ValueKey('collection-next'),
                            label: numbersNextLabel(texts, collection)!,
                            tone: collection.next == MasteryNextKind.confirm
                                ? QuizButtonTone.gold
                                : QuizButtonTone.green,
                            icon: Icons.play_arrow_rounded,
                            onPressed: () => open(next.$1, next.$2),
                          ),
                        const SizedBox(height: 4),
                        QuizTextButton(
                          key: const ValueKey('collection-meanings'),
                          label: resumes
                              ? '${texts.of(QuizTextKeys.numerosSens)} · '
                                    '${texts.of(QuizTextKeys.collectionReprendre)}'
                              : texts.of(QuizTextKeys.numerosSens),
                          color: c.green,
                          onPressed: () => open(
                            CollectionGamePage.routeName,
                            const CollectionGameArguments(),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _filters(QuizTexts texts, QuizColors c) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: QuizLayout.padding(
      context,
      const EdgeInsets.fromLTRB(16, 16, 8, 8),
      maxWidth: QuizLayout.cards,
      safeSides: true,
    ),
    child: Row(
      children: [
        for (final (filter, key) in [
          (_CollectionFilter.all, QuizTextKeys.collectionFiltreToutes),
          (_CollectionFilter.inProgress, QuizTextKeys.collectionFiltreEnCours),
          (_CollectionFilter.juzAmma, QuizTextKeys.collectionFiltreJuzAmma),
          (
            _CollectionFilter.toDiscover,
            QuizTextKeys.collectionFiltreADecouvrir,
          ),
        ])
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Semantics(
              button: true,
              selected: _filter == filter,
              child: GestureDetector(
                onTap: () => setState(() => _filter = filter),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 44),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  alignment: Alignment.center,
                  decoration: quizChoiceDecoration(
                    c,
                    selected: _filter == filter,
                  ),
                  child: Text(
                    texts.of(key),
                    style: QuizTextStyles.poppins(
                      size: 14,
                      weight: FontWeight.w700,
                      color: _filter == filter ? c.green : c.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

class _Header extends StatelessWidget {
  const _Header({
    required this.collection,
    required this.texts,
    required this.showMedals,
  });

  final bool showMedals;

  final SurahCollection collection;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final count = collection.completedCount;
    final title = collection.isEmpty
        ? texts.of(QuizTextKeys.etatsVidesCollectionTitre)
        : count == 0
        ? texts.of(QuizTextKeys.collectionCompleteesZero)
        : count == 1
        ? texts.of(QuizTextKeys.collectionCompleteesUne)
        : texts.of(QuizTextKeys.collectionCompletees, {'n': count});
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
                      texts.of(QuizTextKeys.jeuxCollectionTitre),
                      style: QuizTextStyles.poppins(
                        size: 20,
                        weight: FontWeight.w700,
                        color: c.onFill,
                      ),
                    ),
                  ),
                  if (showMedals)
                    IconButton(
                      key: const ValueKey('collection-medals'),
                      onPressed: () => Navigator.of(context).pushNamed(
                        MedalsPage.routeName,
                        arguments: const MedalsArguments(surahsFirst: true),
                      ),
                      icon: Icon(
                        Icons.workspace_premium_rounded,
                        color: c.goldSoft,
                      ),
                      tooltip: texts.of(QuizTextKeys.bilansMedaillesTitre),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  const SizedBox(width: 8),
                  // Its percentage would be read as a second number; the
                  // title beside it says it all.
                  ExcludeSemantics(
                    child: SizedBox(
                      width: 74,
                      height: 74,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          QuizFilling(
                            value: count / collection.surahs.length,
                            builder: (_, shown) => CircularProgressIndicator(
                              value: shown,
                              strokeWidth: 8,
                              color: c.gold,
                              backgroundColor: c.onFill.withValues(alpha: 0.2),
                            ),
                          ),
                          Center(
                            child: Text(
                              '$count',
                              textScaler: TextScaler.noScaling,
                              style: QuizTextStyles.poppins(
                                size: 18,
                                weight: FontWeight.w800,
                                color: c.onFill,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: QuizTextStyles.poppins(
                            size: 18,
                            weight: FontWeight.w700,
                            color: c.onFill,
                          ),
                        ),
                        Text(
                          collection.isEmpty
                              ? texts.of(QuizTextKeys.etatsVidesCollectionTexte)
                              : texts.of(QuizTextKeys.collectionSousTitre),
                          style: QuizTextStyles.poppins(
                            size: 13.5,
                            color: c.onGreenSoft,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « Comment gagner une sourate ? », while the collection is empty.
class _HowTo extends StatelessWidget {
  const _HowTo({required this.texts, required this.group});

  /// Surahs learned together.
  final int group;

  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return QuizColumn(
      maxWidth: QuizLayout.cards,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              texts.of(QuizTextKeys.collectionCommentTitre),
              style: QuizTextStyles.poppins(
                weight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            for (final (i, step) in [
              texts.of(QuizTextKeys.collectionCommentApprendre, {'n': group}),
              texts.of(QuizTextKeys.collectionCommentExercer),
              texts.of(QuizTextKeys.collectionCommentConfirmer),
            ].indexed)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: c.gold,
                      child: Text(
                        '${i + 1}',
                        textScaler: TextScaler.noScaling,
                        style: QuizTextStyles.poppins(
                          size: 12,
                          weight: FontWeight.w700,
                          color: c.goldInk,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        step,
                        style: QuizTextStyles.poppins(size: 14, color: c.ink),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Text(
              texts.of(QuizTextKeys.collectionCommentNote),
              style: QuizTextStyles.poppins(size: 13, color: c.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

/// What waits today, or why nothing does.
class _Message extends StatelessWidget {
  const _Message({required this.collection, required this.texts});

  final SurahCollection collection;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final (IconData, String?, String)? message = switch (collection.next) {
      MasteryNextKind.confirm => (
        Icons.fact_check_outlined,
        numbersToConfirmText(texts, collection.toConfirm),
        texts.of(QuizTextKeys.numerosAConfirmerTexte),
      ),
      MasteryNextKind.check => (
        Icons.refresh_rounded,
        numbersToCheckText(texts, collection.toCheck),
        texts.of(QuizTextKeys.maitriseAVerifierTexte),
      ),
      _ when collection.needsRefresh => (
        Icons.refresh_rounded,
        texts.of(QuizTextKeys.maitriseRafraichir),
        texts.of(QuizTextKeys.numerosRafraichirTexte),
      ),
      MasteryNextKind.comeBack => (
        Icons.bedtime_outlined,
        texts.of(QuizTextKeys.maitriseDemain),
        numbersComeBackText(texts, collection.total - collection.confirmed),
      ),
      MasteryNextKind.done => (
        Icons.workspace_premium_rounded,
        null,
        texts.of(QuizTextKeys.numerosFini),
      ),
      MasteryNextKind.discover || MasteryNextKind.practise => null,
    };
    if (message == null) return const SizedBox.shrink();
    final (icon, title, text) = message;
    return QuizColumn(
      maxWidth: QuizLayout.cards,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: MasteryNote(
        key: ValueKey('collection-message-${collection.next.name}'),
        icon: icon,
        title: title,
        text: text,
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.texts});

  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return QuizColumn(
      maxWidth: QuizLayout.cards,
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 10),
      child: Wrap(
        spacing: 14,
        runSpacing: 6,
        children: [
          for (final (color, key) in [
            (c.greenFill, QuizTextKeys.collectionLegendeCompletee),
            (c.progressFill, QuizTextKeys.collectionFiltreEnCours),
            (c.surface, QuizTextKeys.collectionFiltreADecouvrir),
          ])
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(4),
                    border: Border.all(color: c.warmBorder),
                  ),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    texts.of(key),
                    style: QuizTextStyles.poppins(
                      size: 12,
                      color: c.inkSecondary,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

/// A surah of the collection: full once its number is known.
class SurahCell extends StatelessWidget {
  const SurahCell({
    super.key,
    required this.surah,
    required this.texts,
    required this.onTap,
  }) : _state = null;

  /// The same surah before its number was known.
  const SurahCell.unknown({super.key, required this.surah, required this.texts})
    : onTap = null,
      _state = SurahCollectionState.toDiscover;

  final CollectedSurah surah;
  final QuizTexts texts;
  final SurahCollectionState? _state;

  /// Null where it only shows what was won.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final (background, number, found, missing) = switch (_state ??
        surah.state) {
      SurahCollectionState.completed => (c.greenFill, c.onFill, c.gold, c.gold),
      SurahCollectionState.inProgress => (
        c.progressFill,
        c.ink,
        c.green,
        c.green.withValues(alpha: 0.2),
      ),
      SurahCollectionState.toDiscover => (
        c.surface,
        c.inkSecondary,
        c.green,
        c.track,
      ),
    };
    return Semantics(
      button: onTap != null,
      excludeSemantics: true,
      onTap: onTap,
      label: texts.of(QuizTextKeys.collectionCaseDescription, {
        'n': surah.surah,
        'sourate': surah.name,
        'etat': surahStateText(texts, surah.state),
      }),
      child: GestureDetector(
        key: ValueKey('surah-${surah.surah}'),
        onTap: switch (onTap) {
          null => null,
          final open => () => QuizPageRoute.openFrom(context, open),
        },
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(10),
            // A gold ring: its medal is won.
            border: _state == null && surah.medalAt != null
                ? Border.all(color: c.goldDeep, width: 3)
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${surah.surah}',
                  style: QuizTextStyles.poppins(
                    size: 13,
                    weight: FontWeight.w700,
                    color: number,
                  ),
                ),
                const SizedBox(height: 2),
                SurahStepDots(
                  done: _state == null ? surah.stepsDone : 0,
                  lit: found,
                  unlit: missing,
                  size: 5,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One dot per step to win a surah, lit once done.
class SurahStepDots extends StatelessWidget {
  const SurahStepDots({
    super.key,
    required this.done,
    required this.lit,
    required this.unlit,
    this.size = 10,
  });

  final int done;
  final Color lit;
  final Color unlit;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var i = 0; i < CollectedSurah.steps; i++) ...[
        if (i > 0) SizedBox(width: size / 2),
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: i < done ? lit : unlit,
            shape: BoxShape.circle,
          ),
        ),
      ],
    ],
  );
}

/// FunCollFiche: one surah, what is known of it and what to do next.
class SurahCardPage extends StatelessWidget {
  static const String routeName = '/quiz-sourate';

  const SurahCardPage({super.key, required this.surah, this.services});

  final int surah;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(SurahCollection, QuizTexts, MasteryOverview?)>(
      load: () async {
        final rules = QuizFeatures(await services.rules.rules());
        return (
          (await services.collection!())!,
          await services.textsRepository.texts(),
          rules.isAvailable(QuizFeature.mastery)
              ? await services.mastery?.load(surah)
              : null,
        );
      },
      reloadOnReturn: true,
      builder: (context, value, _) {
        final c = QuizColors.of(context);
        final (collection, texts, path) = value;
        final card = collection.of(surah);
        final next = _next(collection, card);
        void open(String route, Object arguments) =>
            Navigator.of(context).pushNamed(route, arguments: arguments);

        return Scaffold(
          backgroundColor: c.background,
          body: QuizStatusBar(
            color: c.greenHeader,
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      _SurahCardHeader(card: card, texts: texts),
                      QuizColumn(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              texts.of(QuizTextKeys.collectionFicheCeQueTuSais),
                              style: QuizTextStyles.poppins(
                                weight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: SurahFactTile(
                                key: const ValueKey('surah-number'),
                                title: texts.of(
                                  QuizTextKeys.collectionSavoirNumero,
                                ),
                                subtitle: numberStateText(texts, card),
                                found: card.completed,
                              ),
                            ),
                            if (card.meaning case final meaning?)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: SurahFactTile(
                                  key: const ValueKey('surah-meaning'),
                                  title: texts.of(
                                    QuizTextKeys.collectionSavoirSens,
                                  ),
                                  subtitle: card.meaningFound
                                      ? texts.of(
                                          QuizTextKeys
                                              .collectionSavoirSensTrouve,
                                          {
                                            'sourate': card.name,
                                            'sens': meaning,
                                          },
                                        )
                                      : texts.of(
                                          QuizTextKeys
                                              .collectionSavoirADecouvrir,
                                        ),
                                  found: card.meaningFound,
                                ),
                              ),
                            if (path != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: SurahFactTile(
                                  key: const ValueKey('surah-medal'),
                                  title: texts.of(
                                    QuizTextKeys.maitriseFicheMedaille,
                                  ),
                                  subtitle: _medalText(path, texts),
                                  found: path.medalAt != null,
                                  icon: path.medalAt != null
                                      ? Icons.workspace_premium_rounded
                                      : Icons.emoji_events_outlined,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: QuizColumn(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (next case (
                          final label,
                          final route,
                          final arguments,
                        )) ...[
                          QuizPrimaryButton(
                            key: const ValueKey('surah-find'),
                            label: texts.of(label),
                            tone: QuizButtonTone.gold,
                            icon: Icons.play_arrow_rounded,
                            onPressed: () => open(route, arguments),
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (path != null) ...[
                          QuizPrimaryButton(
                            key: const ValueKey('surah-learn'),
                            label: texts.of(
                              path.medalAt != null
                                  ? QuizTextKeys.maitriseVoirMedaille
                                  : path.started
                                  ? QuizTextKeys.maitriseContinuer
                                  : QuizTextKeys.maitriseApprendre,
                            ),
                            tone: next == null
                                ? QuizButtonTone.gold
                                : QuizButtonTone.green,
                            icon: Icons.workspace_premium_rounded,
                            onPressed: () => path.medalAt == null
                                ? open(
                                    MasteryPage.routeName,
                                    SurahCardArguments(surah),
                                  )
                                : open(
                                    MedalPage.routeName,
                                    MedalArguments.surah(surah),
                                  ),
                          ),
                          const SizedBox(height: 8),
                        ],
                        QuizTextButton(
                          label: texts.of(QuizTextKeys.collectionLire),
                          color: c.green,
                          onPressed: () => Navigator.of(context).pushNamed(
                            '/surah-detail',
                            arguments: SurahDetailArguments(surahNumber: surah),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// What to do for a surah besides its verses: its number first, then the
/// meaning of its name. Null when nothing waits.
(QuizTextKey label, String route, Object arguments)? _next(
  SurahCollection collection,
  CollectedSurah card,
) {
  if (card.number.canConfirm(collection.today)) {
    return (
      QuizTextKeys.numerosBoutonConfirmer,
      NumbersGamePage.routeName,
      const NumbersGameArguments.confirmation(),
    );
  }
  if (!card.number.isLearned) {
    final status = collection.groupOf(card.surah);
    return (
      QuizTextKeys.numerosFicheApprendre,
      status.inProgress
          ? NumbersGamePage.routeName
          : NumbersDiscoverPage.routeName,
      status.inProgress
          ? NumbersGameArguments.practice(status.group)
          : NumberGroupArguments(status.group),
    );
  }
  if (card.meaningToFind) {
    return (
      QuizTextKeys.collectionTrouverSens,
      CollectionGamePage.routeName,
      CollectionGameArguments(surah: card.surah),
    );
  }
  return null;
}

String _medalText(MasteryOverview path, QuizTexts texts) =>
    switch (path.medalAt) {
      final earned? => texts.of(QuizTextKeys.maitriseFicheGagnee, {
        'date': medalDate(earned, texts),
      }),
      null when path.started => confirmedText(
        texts,
        path.confirmed,
        path.total,
      ),
      null => texts.of(QuizTextKeys.maitriseFicheACommencer, {'n': path.total}),
    };

class _SurahCardHeader extends StatelessWidget {
  const _SurahCardHeader({required this.card, required this.texts});

  final CollectedSurah card;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final verses = quran.getVerseCount(card.surah);
    final meccan = quran.getPlaceOfRevelation(card.surah) == 'Makkah';
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.greenHeader, c.greenDark],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: QuizColumn(
          padding: const EdgeInsets.fromLTRB(8, 8, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: c.onFill,
                  size: 28,
                ),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              ),
              Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            texts.of(QuizTextKeys.collectionFicheSourate, {
                              'n': card.surah,
                            }),
                            style: QuizTextStyles.poppins(
                              size: 12.5,
                              weight: FontWeight.w700,
                              color: c.goldSoft,
                            ),
                          ),
                          Text(
                            card.name,
                            style: QuizTextStyles.poppins(
                              size: 26,
                              weight: FontWeight.w700,
                              color: c.onFill,
                            ),
                          ),
                          Text(
                            texts.of(
                              meccan
                                  ? QuizTextKeys.collectionFicheMecquoise
                                  : QuizTextKeys.collectionFicheMedinoise,
                              {'n': verses},
                            ),
                            style: QuizTextStyles.poppins(
                              size: 14,
                              color: c.onGreenSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          quran.getSurahNameArabic(card.surah),
                          textDirection: TextDirection.rtl,
                          style: QuizTextStyles.arabic(
                            size: 54,
                            color: c.goldSoft,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.only(left: 14),
                child: Row(
                  children: [
                    SurahStepDots(
                      done: card.stepsDone,
                      lit: c.gold,
                      unlit: c.onFill.withValues(alpha: 0.3),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        surahStateText(texts, card.state),
                        style: QuizTextStyles.poppins(
                          size: 13.5,
                          color: c.onFill,
                        ),
                      ),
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

/// A fact of a surah: found, or still to discover.
class SurahFactTile extends StatelessWidget {
  const SurahFactTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.found,
    this.badge,
    this.icon,
  });

  /// Instead of the check or the question mark (the medal).
  final IconData? icon;

  final String title;
  final String subtitle;
  final bool found;

  /// « NOUVEAU ».
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: quizCardDecoration(c),
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: found ? c.success : c.hintBackground,
            child: Icon(
              icon ??
                  (found ? Icons.check_rounded : Icons.question_mark_rounded),
              size: 20,
              color: found ? c.onFill : c.onHint,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: QuizTextStyles.poppins(
                    weight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                Text(
                  subtitle,
                  style: QuizTextStyles.poppins(
                    size: 13.5,
                    color: c.inkSecondary,
                  ),
                ),
                if (badge != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: c.gold,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      badge!,
                      style: QuizTextStyles.poppins(
                        size: 11,
                        weight: FontWeight.w700,
                        color: c.goldInk,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
