import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/mastery.dart';
import '../../../domain/entities/quiz/progress/knowledge_key.dart';
import '../../../domain/entities/quiz/quiz_features.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/mastery_usecases.dart';
import '../../widgets/quiz/medal_coin.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_status_bar.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../../widgets/quiz/quiz_verse_card.dart';
import 'collection_page.dart';
import 'mastery_game_page.dart';
import 'mastery_texts.dart';
import 'medal_pages.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

/// Where to go for what [surah] has to do next, null when nothing waits
/// today.
(String route, Object arguments)? masteryNextRoute(MasteryOverview surah) =>
    switch (surah.next) {
      MasteryNextKind.confirm => (
        MasteryGamePage.routeName,
        MasteryGameArguments.confirmation(surah.surah),
      ),
      MasteryNextKind.check => (
        MasteryGamePage.routeName,
        MasteryGameArguments.upkeep(surah.surah),
      ),
      MasteryNextKind.discover => (
        MasteryDiscoverPage.routeName,
        MasteryStepArguments(surah.openStep!.step),
      ),
      MasteryNextKind.practise => (
        MasteryGamePage.routeName,
        MasteryGameArguments.practice(surah.openStep!.step),
      ),
      MasteryNextKind.comeBack || MasteryNextKind.done => null,
    };

class _Path {
  final MasteryOverview surah;
  final QuizTexts texts;

  /// The surah advised after this one, and its name.
  final (int, String)? following;

  /// The collection, where another surah is chosen, is open.
  final bool collection;

  const _Path(this.surah, this.texts, this.following, this.collection);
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
    final following = await load.nextAfter(surah);
    return _Path(
      await load(surah),
      await services.textsRepository.texts(),
      following == null ? null : (following, await load.nameOf(following)),
      QuizFeatures(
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
      builder: (context, path, _) {
        final c = QuizColors.of(context);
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
                      SliverToBoxAdapter(child: _Header(path: path)),
                      SliverToBoxAdapter(child: _Message(path: path)),
                      SliverPadding(
                        padding: QuizLayout.padding(
                          context,
                          const EdgeInsets.fromLTRB(20, 18, 20, 12),
                          safeSides: true,
                        ),
                        sliver: SliverList.separated(
                          itemCount: steps.length + 1,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, i) => i == 0
                              ? Text(
                                  path.texts.of(
                                    QuizTextKeys.maitriseEtapesTitre,
                                  ),
                                  style: QuizTextStyles.poppins(
                                    weight: FontWeight.w700,
                                    color: c.ink,
                                  ),
                                )
                              : _StepTile(
                                  number: i,
                                  status: steps[i - 1],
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
      },
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.path});

  final _Path path;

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
                        MedalCoin(
                          key: const ValueKey('mastery-medal'),
                          arabic: quran.getSurahNameArabic(surah.surah),
                          number: surah.surah,
                          size: 92,
                          muted: surah.medalAt == null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    MasteryBar(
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

/// The verses confirmed, over those learned, in a pale gold.
class MasteryBar extends StatelessWidget {
  const MasteryBar({
    super.key,
    required this.learned,
    required this.confirmed,
    required this.track,
  });

  final double learned;
  final double confirmed;
  final Color track;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    Widget bar(double value, Color color, Color background) =>
        LinearProgressIndicator(
          value: value,
          minHeight: 10,
          color: color,
          backgroundColor: background,
        );
    // The texts under it say the same thing.
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(5),
        child: Stack(
          children: [
            bar(learned, c.gold.withValues(alpha: 0.45), track),
            bar(confirmed, c.gold, Colors.transparent),
          ],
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
    final c = QuizColors.of(context);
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
                'date': medalDate(surah.medalAt!),
              }),
        texts.of(QuizTextKeys.maitriseGagneeTexte),
      ),
      MasteryNextKind.discover || MasteryNextKind.practise =>
        surah.started
            ? null
            : (
                Icons.workspace_premium_outlined,
                null,
                texts.of(QuizTextKeys.maitriseRegle),
              ),
    };
    if (message == null) return const SizedBox.shrink();
    final (icon, title, text) = message;
    return QuizColumn(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
      child: Container(
        key: ValueKey('mastery-message-${surah.next.name}'),
        padding: const EdgeInsets.all(16),
        decoration: quizCardDecoration(c),
        child: Row(
          children: [
            Icon(icon, color: c.goldStroke, size: 30),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    Text(
                      title,
                      style: QuizTextStyles.poppins(
                        weight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                  Text(
                    text,
                    style: QuizTextStyles.poppins(
                      size: 14,
                      color: c.inkBody,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A step: a tap shows its verses, or goes back to the game left open.
class _StepTile extends StatelessWidget {
  const _StepTile({
    required this.number,
    required this.status,
    required this.texts,
  });

  final int number;
  final MasteryStepStatus status;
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
              arguments: MasteryGameArguments.practice(step),
            )
          : Navigator.of(context).pushNamed(
              MasteryDiscoverPage.routeName,
              arguments: MasteryStepArguments(step),
            ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: background,
            child: icon != null
                ? Icon(icon, size: 20, color: ink)
                : Text(
                    '$number',
                    textScaler: TextScaler.noScaling,
                    style: QuizTextStyles.poppins(
                      size: 14,
                      weight: FontWeight.w700,
                      color: ink,
                    ),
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

  const MasteryDiscoverPage({super.key, required this.step, this.services});

  final MasteryStep step;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    final mastery = services.mastery!;
    return QuizLoading<_Verses>(
      load: () async {
        final content = await mastery.content();
        final records = await mastery.repository.verses(step.surah);
        return _Verses(
          step: step,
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

  KnowledgeKey _key(int ayah) => KnowledgeKey.verse(_step.surah, ayah);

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
      arguments: MasteryGameArguments.practice(_step),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final _Verses(:texts, :catalog) = widget.verses;
    final surah = _step.surah;
    final ref = '$surah:$_ayah';
    final last = _ayah == _step.end;
    // Shown before: no need to go through them all again.
    final known = widget.verses.seen.length == _step.verses.length;
    final toKnow = catalog.verseToKnow(surah, _ayah);
    final note = toKnow == null
        ? QuizTextKeys.maitriseNoteLettres
        : toKnow != _ayah
        ? QuizTextKeys.maitriseNoteRefrain
        : null;
    final ready = texts.of(
      widget.verses.learned
          ? QuizTextKeys.maitriseRelu
          : QuizTextKeys.maitrisePret,
    );
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: c.ink,
        title: Text(
          texts.of(QuizTextKeys.maitriseEtape, {'n': widget.verses.number}),
          style: QuizTextStyles.poppins(
            size: 18,
            weight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Center(
              child: Text(
                texts.of(QuizTextKeys.maitriseDecouvrirCompteur, {
                  'n': _ayah - _step.start + 1,
                  'total': _step.end - _step.start + 1,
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
      body: Column(
        children: [
          Expanded(
            child: ListView(
              // Each verse starts at its top.
              key: ValueKey('discover-$_ayah'),
              padding: QuizLayout.padding(
                context,
                const EdgeInsets.fromLTRB(20, 4, 20, 12),
                safeSides: true,
              ),
              children: [
                Text(
                  texts.of(QuizTextKeys.maitriseDecouvrirTexte),
                  style: QuizTextStyles.poppins(
                    size: 14,
                    color: c.inkSecondary,
                  ),
                ),
                const SizedBox(height: 14),
                QuizVerseCard(
                  key: ValueKey('verse-$ref'),
                  surah: surah,
                  ayah: _ayah,
                  reference: '${widget.verses.name} · $ref',
                  french: catalog.translation[ref],
                  texts: texts,
                  audio: _audio,
                ),
                if (note != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      texts.of(note),
                      style: QuizTextStyles.poppins(
                        size: 13.5,
                        color: c.inkSecondary,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: QuizColumn(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  QuizPrimaryButton(
                    key: ValueKey(last ? 'discover-ready' : 'discover-next'),
                    label: last
                        ? ready
                        : texts.of(QuizTextKeys.maitriseVersetSuivant),
                    tone: last && !widget.verses.learned
                        ? QuizButtonTone.gold
                        : QuizButtonTone.green,
                    onPressed: last ? _ready : () => _go(_ayah + 1),
                  ),
                  // Their room is kept from the first verse: the button
                  // above must not move under the finger.
                  if (_step.end > _step.start)
                    Wrap(
                      alignment: known
                          ? WrapAlignment.spaceBetween
                          : WrapAlignment.center,
                      children: [
                        Visibility.maintain(
                          visible: _ayah > _step.start,
                          child: QuizTextButton(
                            key: const ValueKey('discover-previous'),
                            label: texts.of(
                              QuizTextKeys.maitriseVersetPrecedent,
                            ),
                            onPressed: () => _go(_ayah - 1),
                          ),
                        ),
                        if (known)
                          Visibility.maintain(
                            visible: !last,
                            child: QuizTextButton(
                              key: const ValueKey('discover-skip'),
                              label: ready,
                              color: c.green,
                              onPressed: _ready,
                            ),
                          ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
