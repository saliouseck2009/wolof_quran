import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/quiz_motion.dart';
import '../../../domain/entities/quiz/mastery.dart';
import '../../../domain/entities/quiz/progress/knowledge_key.dart';
import '../../../domain/entities/quiz/quiz_features.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/surah_sound.dart';
import '../../../domain/usecases/quiz/mastery_usecases.dart';
import '../../widgets/quiz/mastery_widgets.dart';
import '../../widgets/quiz/medal_coin.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_effects.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_status_bar.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../../widgets/quiz/verse_clips.dart';
import '../../widgets/quiz/verse_leaf.dart';
import '../../widgets/quiz/verse_sound_bar.dart';
import 'collection_page.dart';
import 'mastery_game_page.dart';
import 'mastery_texts.dart';
import 'medal_pages.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';
import 'surah_sound_gate.dart';

/// Where to go for what [surah] has to do next, null when nothing waits
/// today.
(String route, Object arguments)? masteryNextRoute(MasteryOverview surah) =>
    switch (surah.next) {
      MasteryNextKind.confirm => (
        MasteryGamePage.routeName,
        MasteryGameArguments.confirmation(surah.surah, surah.way),
      ),
      MasteryNextKind.check => (
        MasteryGamePage.routeName,
        MasteryGameArguments.upkeep(surah.surah, surah.way),
      ),
      MasteryNextKind.discover => (
        MasteryDiscoverPage.routeName,
        MasteryStepArguments(surah.openStep!.step, surah.way),
      ),
      MasteryNextKind.practise => (
        MasteryGamePage.routeName,
        MasteryGameArguments.practice(surah.openStep!.step, surah.way),
      ),
      MasteryNextKind.comeBack || MasteryNextKind.done => null,
    };

class _Path {
  /// The path of the surah in each way open to the player.
  final Map<MasteryWay, MasteryOverview> ways;

  /// The one on screen.
  final MasteryWay way;
  final QuizTexts texts;

  /// The surah advised after this one, and its name.
  final (int, String)? following;

  /// The collection, where another surah is chosen, is open.
  final bool collection;

  const _Path({
    required this.ways,
    required this.way,
    required this.texts,
    required this.following,
    required this.collection,
  });

  MasteryOverview get surah => ways[way]!;

  _Path inWay(MasteryWay way) => _Path(
    ways: ways,
    way: way,
    texts: texts,
    following: following,
    collection: collection,
  );
}

/// The path of a surah to its medal: its steps, and one button for what
/// comes next.
class MasteryPage extends StatelessWidget {
  static const String routeName = '/quiz-parcours';

  const MasteryPage({super.key, required this.surah, this.services});

  final int surah;
  final QuizServices? services;

  Future<_Path> _load(QuizServices services) async {
    final load = services.mastery!.load;
    return _Path(
      following: await services.mastery!.following(surah),
      ways: await load.ways(surah),
      way: (await load(surah)).way,
      texts: await services.textsRepository.texts(),
      collection: QuizFeatures(
        await services.rules.rules(),
      ).isAvailable(QuizFeature.collection),
    );
  }

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<_Path>(
      // The day may change while a game is open: verses are then to confirm.
      reloadOnReturn: true,
      load: () => _load(services),
      builder: (context, path, _) => _PathBody(path: path),
    );
  }
}

class _PathBody extends StatefulWidget {
  const _PathBody({required this.path});

  final _Path path;

  @override
  State<_PathBody> createState() => _PathBodyState();
}

class _PathBodyState extends State<_PathBody> {
  /// Kept when the player is back from a game: only a touch changes it.
  late MasteryWay _way = widget.path.way;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final path = widget.path.inWay(
      widget.path.ways.containsKey(_way) ? _way : widget.path.way,
    );
    final MasteryOverview(:steps) = path.surah;
    return Scaffold(
      backgroundColor: c.background,
      body: QuizStatusBar(
        color: c.greenHeader,
        child: Column(
          children: [
            Expanded(
              child: CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: _Header(
                      path: path,
                      onWay: (way) => setState(() => _way = way),
                    ),
                  ),
                  SliverToBoxAdapter(child: _Message(path: path)),
                  SliverPadding(
                    padding: QuizLayout.padding(
                      context,
                      const EdgeInsets.fromLTRB(20, 18, 20, 12),
                      safeSides: true,
                    ),
                    sliver: SliverList.separated(
                      itemCount: steps.length + 1,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) => i == 0
                          ? Text(
                              path.texts.of(QuizTextKeys.maitriseEtapesTitre),
                              style: QuizTextStyles.poppins(
                                weight: FontWeight.w700,
                                color: c.ink,
                              ),
                            )
                          : _StepTile(
                              // Another way is another step: its mark must
                              // not hop as if it had just been learned.
                              key: ValueKey((path.way, i)),
                              number: i,
                              status: steps[i - 1],
                              way: path.way,
                              texts: path.texts,
                            ),
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(top: false, child: _Actions(path: path)),
          ],
        ),
      ),
    );
  }
}

/// « En lisant » or « À l'oreille », on the green of the header.
class _WaySwitch extends StatelessWidget {
  const _WaySwitch({required this.path, required this.onWay});

  final _Path path;
  final ValueChanged<MasteryWay> onWay;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: c.onFill.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          for (final way in path.ways.keys)
            Expanded(
              child: Semantics(
                container: true,
                button: true,
                selected: way == path.way,
                child: GestureDetector(
                  key: ValueKey('way-${way.name}'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onWay(way),
                  child: AnimatedContainer(
                    duration: QuizMotion.reduced(context)
                        ? Duration.zero
                        : QuizMotion.fade,
                    constraints: const BoxConstraints(minHeight: 40),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: way == path.way
                          ? c.onFill
                          : c.onFill.withValues(alpha: 0),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          way == MasteryWay.reading
                              ? Icons.menu_book_rounded
                              : Icons.headphones_rounded,
                          size: 18,
                          color: way == path.way ? c.greenDark : c.onFill,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            path.texts.of(
                              way == MasteryWay.reading
                                  ? QuizTextKeys.oreilleChoixLire
                                  : QuizTextKeys.oreilleChoixEcouter,
                            ),
                            style: QuizTextStyles.poppins(
                              size: 14,
                              weight: FontWeight.w700,
                              color: way == path.way ? c.greenDark : c.onFill,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.path, required this.onWay});

  final _Path path;
  final ValueChanged<MasteryWay> onWay;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final _Path(:surah, :texts) = path;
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
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                  if (path.collection)
                    IconButton(
                      key: const ValueKey('mastery-others'),
                      onPressed: () => Navigator.of(
                        context,
                      ).pushNamed(CollectionPage.routeName),
                      icon: Icon(Icons.grid_view_rounded, color: c.onFill),
                      tooltip: texts.of(QuizTextKeys.maitriseAutreSourate),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                texts.of(QuizTextKeys.maitriseCarteLabel, {
                                  'n': surah.surah,
                                  'versets': surah.verseCount,
                                }),
                                style: QuizTextStyles.poppins(
                                  size: 12.5,
                                  weight: FontWeight.w700,
                                  color: c.goldSoft,
                                ),
                              ),
                              Text(
                                surah.name,
                                style: QuizTextStyles.poppins(
                                  size: 26,
                                  weight: FontWeight.w700,
                                  color: c.onFill,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        QuizHop(
                          value: surah.medalAt != null,
                          child: MedalCoin(
                            key: const ValueKey('mastery-medal'),
                            arabic: quran.getSurahNameArabic(surah.surah),
                            number: surah.surah,
                            size: 92,
                            muted: surah.medalAt == null,
                          ),
                        ),
                      ],
                    ),
                    if (path.ways.length > 1) ...[
                      const SizedBox(height: 14),
                      _WaySwitch(path: path, onWay: onWay),
                    ],
                    const SizedBox(height: 14),
                    MasteryFillingBar(
                      key: ValueKey(path.way),
                      learned: surah.learned / surah.total,
                      confirmed: surah.confirmed / surah.total,
                      track: c.onFill.withValues(alpha: 0.2),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      confirmedText(texts, surah.confirmed, surah.total),
                      style: QuizTextStyles.poppins(
                        size: 14,
                        weight: FontWeight.w600,
                        color: c.onFill,
                      ),
                    ),
                    if (surah.learned > surah.confirmed)
                      Text(
                        learnedText(texts, surah.learned, surah.total),
                        style: QuizTextStyles.poppins(
                          size: 13.5,
                          color: c.onGreenSoft,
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

/// The rule at the start, then what waits.
class _Message extends StatelessWidget {
  const _Message({required this.path});

  final _Path path;

  @override
  Widget build(BuildContext context) {
    final _Path(:surah, :texts) = path;
    final (IconData, String?, String)? message = switch (surah.next) {
      MasteryNextKind.confirm => (
        Icons.fact_check_outlined,
        toConfirmText(texts, surah.toConfirm),
        texts.of(QuizTextKeys.maitriseAConfirmerTexte),
      ),
      MasteryNextKind.check => (
        Icons.refresh_rounded,
        toCheckText(texts, surah.toCheck),
        texts.of(QuizTextKeys.maitriseAVerifierTexte),
      ),
      _ when surah.needsRefresh => (
        Icons.refresh_rounded,
        texts.of(QuizTextKeys.maitriseRafraichir),
        texts.of(QuizTextKeys.maitriseRafraichirTexte),
      ),
      MasteryNextKind.comeBack => (
        Icons.bedtime_outlined,
        texts.of(QuizTextKeys.maitriseDemain),
        comeBackText(texts, surah.total - surah.confirmed),
      ),
      MasteryNextKind.done => (
        Icons.workspace_premium_rounded,
        surah.medalAt == null
            ? null
            : texts.of(QuizTextKeys.maitriseGagnee, {
                'date': medalDate(surah.medalAt!, texts),
              }),
        texts.of(
          path.ways.length > 1 && path.ways.values.every((s) => s.isComplete)
              ? QuizTextKeys.oreilleDeuxFacons
              : surah.way == MasteryWay.listening
              ? QuizTextKeys.oreilleGagneeTexte
              : QuizTextKeys.maitriseGagneeTexte,
        ),
      ),
      MasteryNextKind.discover || MasteryNextKind.practise =>
        surah.started
            ? null
            : (
                Icons.workspace_premium_outlined,
                null,
                texts.of(switch ((surah.way, surah.medalAt)) {
                  (MasteryWay.reading, null) => QuizTextKeys.maitriseRegle,
                  (MasteryWay.listening, null) => QuizTextKeys.oreilleRegle,
                  (MasteryWay.reading, _) =>
                    QuizTextKeys.oreilleRegleMedailleLire,
                  (MasteryWay.listening, _) =>
                    QuizTextKeys.oreilleRegleMedaille,
                }),
              ),
    };
    if (message == null) return const SizedBox.shrink();
    final (icon, title, text) = message;
    return QuizColumn(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: MasteryNote(
        key: ValueKey('mastery-message-${surah.next.name}'),
        icon: icon,
        title: title,
        text: text,
      ),
    );
  }
}

/// A step: a tap shows its verses, or goes back to the game left open.
class _StepTile extends StatelessWidget {
  const _StepTile({
    super.key,
    required this.number,
    required this.status,
    required this.way,
    required this.texts,
  });

  final int number;
  final MasteryStepStatus status;
  final MasteryWay way;
  final QuizTexts texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final MasteryStepStatus(:step, :stage) = status;
    final (background, ink, IconData? icon) = switch (stage) {
      MasteryStepStage.confirmed => (c.success, c.onFill, Icons.check_rounded),
      MasteryStepStage.toConfirm => (
        c.goldPill,
        c.onGold,
        Icons.schedule_rounded,
      ),
      MasteryStepStage.toPractise => (c.gold, c.goldInk, null),
      MasteryStepStage.toDiscover => (c.track, c.inkBody, null),
    };
    return QuizCard(
      key: ValueKey('step-$number'),
      padding: const EdgeInsets.all(12),
      onTap: () => status.inProgress
          ? Navigator.of(context).pushNamed(
              MasteryGamePage.routeName,
              arguments: MasteryGameArguments.practice(step, way),
            )
          : Navigator.of(context).pushNamed(
              MasteryDiscoverPage.routeName,
              arguments: MasteryStepArguments(step, way),
            ),
      child: Row(
        children: [
          // Changes when the player is back from an exercise.
          QuizHop(
            value: stage,
            child: _StepMark(
              number: number,
              status: status,
              background: background,
              ink: ink,
              icon: icon,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  texts.of(QuizTextKeys.maitriseEtape, {'n': number}),
                  style: QuizTextStyles.poppins(
                    size: 14.5,
                    weight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                Text(
                  stepVersesText(texts, step),
                  style: QuizTextStyles.poppins(
                    size: 13,
                    color: c.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 130),
            child: Text(
              switch (stage) {
                MasteryStepStage.confirmed => texts.of(
                  QuizTextKeys.maitriseEtatConfirmee,
                ),
                MasteryStepStage.toConfirm => texts.of(
                  QuizTextKeys.maitriseEtatAConfirmer,
                ),
                MasteryStepStage.toPractise => texts.of(
                  QuizTextKeys.maitriseEtatEnCours,
                  {'n': status.learned, 'total': step.verses.length},
                ),
                MasteryStepStage.toDiscover => texts.of(
                  QuizTextKeys.maitriseEtatADecouvrir,
                ),
              },
              textAlign: TextAlign.end,
              style: QuizTextStyles.poppins(
                size: 13,
                weight: FontWeight.w700,
                color: switch (stage) {
                  MasteryStepStage.confirmed => c.onSuccess,
                  MasteryStepStage.toConfirm => c.onGold,
                  MasteryStepStage.toPractise => c.green,
                  MasteryStepStage.toDiscover => c.inkSecondary,
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The number of a step, or what it became. A ring around the step being
/// learned: it grows with its verses.
class _StepMark extends StatelessWidget {
  const _StepMark({
    required this.number,
    required this.status,
    required this.background,
    required this.ink,
    required this.icon,
  });

  final int number;
  final MasteryStepStatus status;
  final Color background;
  final Color ink;
  final IconData? icon;

  static const double _size = 34;
  static const double _ring = 3;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final learning = status.stage == MasteryStepStage.toPractise;
    final mark = CircleAvatar(
      radius: _size / 2 - (learning ? _ring + 1.5 : 0),
      backgroundColor: background,
      child: icon != null
          ? Icon(icon, size: 20, color: ink)
          : Text(
              '$number',
              textScaler: TextScaler.noScaling,
              style: QuizTextStyles.poppins(
                size: learning ? 12 : 14,
                weight: FontWeight.w700,
                color: ink,
              ),
            ),
    );
    if (!learning) return mark;
    return SizedBox.square(
      dimension: _size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // The text at the end of the row says the same thing.
          ExcludeSemantics(
            child: QuizFilling(
              value: status.learned / status.step.verses.length,
              // The steps of a long surah come back on screen.
              fills: false,
              builder: (_, shown) => SizedBox.square(
                dimension: _size - _ring,
                child: CircularProgressIndicator(
                  value: shown,
                  strokeWidth: _ring,
                  color: c.goldDeep,
                  backgroundColor: c.track,
                ),
              ),
            ),
          ),
          mark,
        ],
      ),
    );
  }
}

/// What comes next, or the next surah when nothing waits.
class _Actions extends StatelessWidget {
  const _Actions({required this.path});

  final _Path path;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final _Path(:surah, :texts, :following) = path;
    final open = surah.openStep;
    final step = open == null ? 0 : surah.steps.indexOf(open) + 1;
    final next = masteryNextRoute(surah);
    return QuizColumn(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (next != null)
            QuizPrimaryButton(
              key: const ValueKey('mastery-next'),
              label: switch (surah.next) {
                MasteryNextKind.confirm => texts.of(
                  QuizTextKeys.maitriseBoutonConfirmer,
                ),
                MasteryNextKind.check => texts.of(
                  QuizTextKeys.maitriseBoutonVerifier,
                ),
                MasteryNextKind.discover => texts.of(
                  QuizTextKeys.maitriseBoutonDecouvrir,
                  {'n': step},
                ),
                _ => texts.of(
                  open!.inProgress
                      ? QuizTextKeys.maitriseBoutonReprendre
                      : QuizTextKeys.maitriseBoutonExercer,
                  {'n': step},
                ),
              },
              tone: surah.next == MasteryNextKind.confirm
                  ? QuizButtonTone.gold
                  : QuizButtonTone.green,
              onPressed: () =>
                  Navigator.of(context).pushNamed(next.$1, arguments: next.$2),
            )
          else if (following case (final number, final name))
            QuizPrimaryButton(
              key: const ValueKey('mastery-following'),
              label: texts.of(QuizTextKeys.maitriseBoutonSuivante, {
                'sourate': name,
              }),
              onPressed: () => Navigator.of(context).pushReplacementNamed(
                MasteryPage.routeName,
                arguments: SurahCardArguments(number),
              ),
            ),
          if (surah.medalAt != null) ...[
            const SizedBox(height: 6),
            QuizTextButton(
              key: const ValueKey('mastery-see-medal'),
              label: texts.of(QuizTextKeys.maitriseVoirMedaille),
              color: c.green,
              onPressed: () => Navigator.of(context).pushNamed(
                MedalPage.routeName,
                arguments: MedalArguments.surah(surah.surah),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Verses {
  final MasteryStep step;
  final MasteryWay way;

  /// The files of each verse of the surah, by ear only.
  final Map<int, VerseSound>? sounds;
  final int number;
  final String name;
  final MasteryCatalog catalog;
  final QuizTexts texts;

  /// Verses of the step already shown before.
  final Set<int> seen;

  /// Every verse is learned: they are only read again.
  final bool learned;

  const _Verses({
    required this.step,
    required this.way,
    required this.sounds,
    required this.number,
    required this.name,
    required this.catalog,
    required this.texts,
    required this.seen,
    required this.learned,
  });

  /// Where to start: the first verse never shown.
  int get start => seen.isEmpty
      ? step.start
      : step.verses.firstWhere(
          (ayah) => !seen.contains(ayah),
          orElse: () => step.start,
        );
}

/// The verses of a step one by one, to read and listen to. The questions
/// open once all of them were shown.
class MasteryDiscoverPage extends StatelessWidget {
  static const String routeName = '/quiz-parcours-versets';

  const MasteryDiscoverPage({
    super.key,
    required this.step,
    this.way = MasteryWay.reading,
    this.services,
  });

  final MasteryStep step;
  final MasteryWay way;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return way == MasteryWay.reading
        ? _page(services, null)
        : SurahSoundGate(
            surah: step.surah,
            services: services,
            builder: (_, sounds) => _page(services, sounds),
          );
  }

  Widget _page(QuizServices services, Map<int, VerseSound>? sounds) {
    final mastery = services.mastery!;
    return QuizLoading<_Verses>(
      load: () async {
        final content = await mastery.content();
        final records = await mastery.repository.verses(step.surah, way);
        return _Verses(
          step: step,
          way: way,
          sounds: sounds,
          number: content.plan.stepsOf(step.surah).indexOf(step) + 1,
          name: await mastery.load.nameOf(step.surah),
          catalog: content.catalog,
          texts: await services.textsRepository.texts(),
          seen: {
            for (final ayah in step.verses)
              if (records[ayah]?.discovered ?? false) ayah,
          },
          learned: step.verses.every(
            (ayah) => records[ayah]?.state.isLearned ?? false,
          ),
        );
      },
      builder: (context, verses, _) =>
          _Discover(verses: verses, mastery: mastery),
    );
  }
}

class _Discover extends StatefulWidget {
  const _Discover({required this.verses, required this.mastery});

  final _Verses verses;
  final MasteryServices mastery;

  @override
  State<_Discover> createState() => _DiscoverState();
}

class _DiscoverState extends State<_Discover> {
  late final _audio = widget.mastery.audio();
  late int _ayah = widget.verses.start;

  /// Kept when the phone turns: the voice goes on, the verse stays where it
  /// was scrolled to.
  final _leafKey = GlobalKey();
  final _controlsKey = GlobalKey();

  MasteryStep get _step => widget.verses.step;

  @override
  void initState() {
    super.initState();
    _shown();
  }

  @override
  void dispose() {
    _audio?.stop();
    super.dispose();
  }

  KnowledgeKey _key(int ayah) =>
      KnowledgeKey.verse(_step.surah, ayah, widget.verses.way);

  Future<void> _shown() async {
    if (_step.verses.contains(_ayah) && !widget.verses.seen.contains(_ayah)) {
      await widget.mastery.repository.discover([_key(_ayah)]);
    }
  }

  void _go(int ayah) {
    _audio?.stop();
    setState(() => _ayah = ayah);
    _shown();
  }

  Future<void> _ready() async {
    final navigator = Navigator.of(context);
    await _audio?.stop();
    if (widget.verses.learned) return navigator.pop();
    // Each one was shown, but its write may still be on its way.
    await widget.mastery.repository.discover(_step.verses.map(_key));
    if (!mounted) return;
    await navigator.pushReplacementNamed(
      MasteryGamePage.routeName,
      arguments: MasteryGameArguments.practice(_step, widget.verses.way),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final _Verses(:texts, :catalog, :name, :number) = widget.verses;
    final surah = _step.surah;
    final toKnow = catalog.verseToKnow(surah, _ayah);
    final note = toKnow == null
        ? QuizTextKeys.maitriseNoteLettres
        : toKnow != _ayah
        ? QuizTextKeys.maitriseNoteRefrain
        : null;
    final current = _ayah - _step.start + 1;
    final total = _step.end - _step.start + 1;
    final leaf = VerseLeaf(
      key: _leafKey,
      surah: surah,
      ayah: _ayah,
      translation: catalog.translation['$surah:$_ayah']!,
      note: note == null ? null : texts.of(note),
      left: total - current,
    );
    // A very large text is for the verse: here it would take its room.
    final controls = MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.3,
      child: Column(
        key: _controlsKey,
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_sound() case final sound?) ...[
            sound,
            const SizedBox(height: 14),
          ],
          ..._buttons(),
        ],
      ),
    );
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: c.ink,
        centerTitle: true,
        leading: Navigator.of(context).canPop()
            ? IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back_rounded),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              )
            : null,
        title: Column(
          children: [
            Text(
              texts.of(QuizTextKeys.maitriseEtape, {'n': number}),
              style: QuizTextStyles.poppins(
                size: 18,
                weight: FontWeight.w700,
                height: 1.2,
                color: c.ink,
              ),
            ),
            Text(
              name,
              style: QuizTextStyles.poppins(
                size: 13,
                height: 1.2,
                color: c.inkSecondary,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: Text(
                texts.of(QuizTextKeys.maitriseDecouvrirCompteur, {
                  'n': current,
                  'total': total,
                }),
                style: QuizTextStyles.poppins(
                  size: 14,
                  weight: FontWeight.w700,
                  color: c.inkSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: QuizColumn(
          maxWidth: QuizLayout.question(context),
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
          child: Column(
            children: [
              VerseLeafProgress(current: current, total: total),
              const SizedBox(height: 14),
              Expanded(
                child: QuizLayout.isSideways(context)
                    ? Row(
                        spacing: 20,
                        children: [
                          Expanded(flex: 3, child: leaf),
                          Expanded(
                            flex: 2,
                            child: SingleChildScrollView(child: controls),
                          ),
                        ],
                      )
                    : Column(
                        children: [
                          Expanded(child: leaf),
                          const SizedBox(height: 14),
                          controls,
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The voices of the verse, null when nothing can play them.
  Widget? _sound() {
    final _Verses(:texts, :sounds) = widget.verses;
    final ref = '${_step.surah}:$_ayah';
    if (sounds != null) {
      return VerseClipBar(
        key: ValueKey('clips-$ref'),
        reference: ref,
        sound: sounds[_ayah]!,
        texts: texts,
        clips: widget.mastery.clips,
      );
    }
    final audio = _audio;
    return audio == null
        ? null
        : VerseRecitationBar(
            key: ValueKey('recitation-$ref'),
            surah: _step.surah,
            ayah: _ayah,
            texts: texts,
            audio: audio,
          );
  }

  List<Widget> _buttons() {
    final _Verses(:texts, :learned, :seen) = widget.verses;
    final last = _ayah == _step.end;
    final ready = texts.of(
      learned ? QuizTextKeys.maitriseRelu : QuizTextKeys.maitrisePret,
    );
    return [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          // There from the first verse: the button beside it must not move
          // under the finger.
          if (_step.end > _step.start)
            QuizIconButton(
              key: const ValueKey('discover-previous'),
              icon: Icons.arrow_back_rounded,
              label: texts.of(QuizTextKeys.maitriseVersetPrecedent),
              onPressed: _ayah > _step.start ? () => _go(_ayah - 1) : null,
            ),
          Expanded(
            child: QuizPrimaryButton(
              key: ValueKey(last ? 'discover-ready' : 'discover-next'),
              label: last
                  ? ready
                  : texts.of(QuizTextKeys.maitriseVersetSuivant),
              tone: last && !learned
                  ? QuizButtonTone.gold
                  : QuizButtonTone.green,
              onPressed: last ? _ready : () => _go(_ayah + 1),
            ),
          ),
        ],
      ),
      // The relief of the buttons, painted under them.
      const SizedBox(height: 5),
      // Shown before: no need to go through them all again.
      if (_step.end > _step.start && seen.length == _step.verses.length)
        // Keeps its place at the last verse, but cannot be touched or read.
        Visibility(
          visible: !last,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: QuizTextButton(
            key: const ValueKey('discover-skip'),
            label: ready,
            color: QuizColors.of(context).green,
            onPressed: _ready,
          ),
        ),
    ];
  }
}
