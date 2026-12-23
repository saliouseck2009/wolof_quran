import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/navigation/surah_detail_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_features.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/surah_facts_catalog.dart';
import '../../../domain/usecases/quiz/collection_usecases.dart';
import '../../../domain/usecases/quiz/surah_test_usecases.dart';
import '../../widgets/quiz/quiz_status_bar.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'collection_game_page.dart';
import 'medal_pages.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';
import 'surah_test_page.dart';

enum _CollectionFilter { all, inProgress, juzAmma, toDiscover }

/// FunColl and FunCollVide: the 114 surahs, what is known of each and the
/// training.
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
        (await services.rules.rules()).collectionQuestionCount,
        QuizFeatures(
          await services.rules.rules(),
        ).isAvailable(QuizFeature.surahTest),
      ),
      builder: (context, value, reload) {
        final c = QuizColors.of(context);
        final (collection, texts, resumes, questions, showMedals) = value;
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
                      if (collection.isEmpty)
                        SliverToBoxAdapter(child: _HowTo(texts: texts)),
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
                            itemBuilder: (context, i) => _SurahCell(
                              surah: shown[i],
                              texts: texts,
                              onTap: () async {
                                await Navigator.of(context).pushNamed(
                                  SurahCardPage.routeName,
                                  arguments: SurahCardArguments(shown[i].surah),
                                );
                                reload();
                              },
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
                    child: QuizPrimaryButton(
                      key: const ValueKey('collection-train'),
                      label: resumes
                          ? texts.of(QuizTextKeys.collectionReprendre)
                          : collection.isEmpty
                          ? texts.of(QuizTextKeys.collectionCommencer)
                          : texts.of(QuizTextKeys.collectionEntrainer, {
                              'n': questions,
                            }),
                      icon: Icons.play_arrow_rounded,
                      onPressed: () async {
                        await Navigator.of(context).pushNamed(
                          CollectionGamePage.routeName,
                          arguments: const CollectionGameArguments(),
                        );
                        reload();
                      },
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
                  SizedBox(
                    width: 74,
                    height: 74,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: count / collection.surahs.length,
                          strokeWidth: 8,
                          color: c.gold,
                          backgroundColor: c.onFill.withValues(alpha: 0.2),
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
  const _HowTo({required this.texts});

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
            for (final (i, key) in [
              QuizTextKeys.collectionCommentNumero,
              QuizTextKeys.collectionCommentNom,
              QuizTextKeys.collectionCommentSens,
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
                        texts.of(key),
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

class _SurahCell extends StatelessWidget {
  const _SurahCell({
    required this.surah,
    required this.texts,
    required this.onTap,
  });

  final CollectedSurah surah;
  final QuizTexts texts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final (background, number, found, missing) = switch (surah.state) {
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
      button: true,
      excludeSemantics: true,
      onTap: onTap,
      label: texts.of(QuizTextKeys.collectionCaseDescription, {
        'n': surah.surah,
        'sourate': surah.name,
        'trouves': surah.foundCount,
        'total': surah.facts.length,
      }),
      child: GestureDetector(
        key: ValueKey('surah-${surah.surah}'),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(10),
            // A gold ring: its medal is won.
            border: surah.medalAt != null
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
                SurahFactDots(
                  facts: surah.facts.values.toList(),
                  found: found,
                  missing: missing,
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

/// One dot per fact, lit once found.
class SurahFactDots extends StatelessWidget {
  const SurahFactDots({
    super.key,
    required this.facts,
    required this.found,
    required this.missing,
    this.size = 10,
  });

  final List<bool> facts;
  final Color found;
  final Color missing;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final (i, lit) in facts.indexed) ...[
        if (i > 0) SizedBox(width: size / 2),
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            color: lit ? found : missing,
            shape: BoxShape.circle,
          ),
        ),
      ],
    ],
  );
}

/// What a fact is called, and what it says once found.
extension SurahFactTexts on CollectedSurah {
  String factTitle(QuizTexts texts, SurahFactKind kind) =>
      texts.of(switch (kind) {
        SurahFactKind.number => QuizTextKeys.collectionSavoirNumero,
        SurahFactKind.name => QuizTextKeys.collectionSavoirNom,
        SurahFactKind.meaning => QuizTextKeys.collectionSavoirSens,
      });

  String factFound(QuizTexts texts, SurahFactKind kind) => switch (kind) {
    SurahFactKind.number => texts.of(
      QuizTextKeys.collectionSavoirNumeroTrouve,
      {'n': surah},
    ),
    SurahFactKind.name => texts.of(QuizTextKeys.collectionSavoirNomTrouve, {
      'n': surah,
      'sourate': name,
    }),
    SurahFactKind.meaning => texts.of(QuizTextKeys.collectionSavoirSensTrouve, {
      'sourate': name,
      'sens': meaning ?? '',
    }),
  };
}

/// FunCollFiche: one surah, its facts and the missing one to find.
class SurahCardPage extends StatelessWidget {
  static const String routeName = '/quiz-sourate';

  const SurahCardPage({super.key, required this.surah, this.services});

  final int surah;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(CollectedSurah, QuizTexts, SurahTestOverview?)>(
      load: () async {
        final rules = QuizFeatures(await services.rules.rules());
        return (
          (await services.collection!())!.of(surah),
          await services.textsRepository.texts(),
          rules.isAvailable(QuizFeature.surahTest)
              ? await services.surahTests?.load(surah)
              : null,
        );
      },
      builder: (context, value, reload) {
        final c = QuizColors.of(context);
        final (card, texts, test) = value;
        final missing = card.missing;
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
                            for (final entry in card.facts.entries)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: SurahFactTile(
                                  title: card.factTitle(texts, entry.key),
                                  subtitle: entry.value
                                      ? card.factFound(texts, entry.key)
                                      : texts.of(
                                          QuizTextKeys
                                              .collectionSavoirADecouvrir,
                                        ),
                                  found: entry.value,
                                ),
                              ),
                            if (test != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 12),
                                child: SurahFactTile(
                                  key: const ValueKey('surah-medal'),
                                  title: texts.of(
                                    QuizTextKeys.epreuveFicheMedaille,
                                  ),
                                  subtitle: _medalText(card, test, texts),
                                  found: card.medalAt != null,
                                  icon: card.medalAt != null
                                      ? Icons.workspace_premium_rounded
                                      : card.completed
                                      ? Icons.emoji_events_outlined
                                      : Icons.lock_outline_rounded,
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
                        if (missing != null) ...[
                          QuizPrimaryButton(
                            key: const ValueKey('surah-find'),
                            label: texts.of(switch (missing) {
                              SurahFactKind.number =>
                                QuizTextKeys.collectionTrouverNumero,
                              SurahFactKind.name =>
                                QuizTextKeys.collectionTrouverNom,
                              SurahFactKind.meaning =>
                                QuizTextKeys.collectionTrouverSens,
                            }),
                            tone: QuizButtonTone.gold,
                            icon: Icons.play_arrow_rounded,
                            onPressed: () async {
                              await Navigator.of(context).pushNamed(
                                CollectionGamePage.routeName,
                                arguments: CollectionGameArguments(
                                  surah: surah,
                                ),
                              );
                              reload();
                            },
                          ),
                          const SizedBox(height: 8),
                        ],
                        if (missing == null && test != null) ...[
                          QuizPrimaryButton(
                            key: const ValueKey('surah-test'),
                            label: texts.of(
                              card.medalAt == null
                                  ? QuizTextKeys.epreuveGagnerMedaille
                                  : QuizTextKeys.epreuveVoirMedaille,
                            ),
                            tone: QuizButtonTone.gold,
                            icon: Icons.workspace_premium_rounded,
                            onPressed: () async {
                              await Navigator.of(context).pushNamed(
                                card.medalAt == null
                                    ? SurahTestPage.routeName
                                    : MedalPage.routeName,
                                arguments: card.medalAt == null
                                    ? SurahCardArguments(surah)
                                    : MedalArguments.surah(surah),
                              );
                              reload();
                            },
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

String _medalText(
  CollectedSurah card,
  SurahTestOverview test,
  QuizTexts texts,
) => card.medalAt != null
    ? texts.of(QuizTextKeys.epreuveFicheMedailleGagnee, {
        'date': medalDate(card.medalAt!),
      })
    : !card.completed
    ? texts.of(QuizTextKeys.epreuveFicheMedailleVerrou)
    : test.parts.length > 1
    ? texts.of(QuizTextKeys.epreuveFicheMedailleParties, {
        'n': test.parts.length,
      })
    : texts.of(QuizTextKeys.epreuveFicheMedaillePrete, {
        'n': test.parts.single.questionCount,
      });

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
                    SurahFactDots(
                      facts: card.facts.values.toList(),
                      found: c.gold,
                      missing: c.onFill.withValues(alpha: 0.3),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        card.foundCount <= 1
                            ? texts.of(QuizTextKeys.collectionFicheSavoirsUn, {
                                'n': card.foundCount,
                                'total': card.facts.length,
                              })
                            : texts.of(QuizTextKeys.collectionFicheSavoirs, {
                                'n': card.foundCount,
                                'total': card.facts.length,
                              }),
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
