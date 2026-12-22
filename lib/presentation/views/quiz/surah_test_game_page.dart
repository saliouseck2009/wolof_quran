import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_rules.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/entities/quiz/surah_test.dart';
import '../../../domain/usecases/quiz/surah_test_usecases.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/medal_coin.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../../widgets/quiz/surah_test_verse_card.dart';
import 'collection_page.dart';
import 'manche_page.dart';
import 'medal_pages.dart';
import 'quiz_home_page.dart';
import 'quiz_loading.dart';
import 'quiz_question_view.dart';
import 'quiz_services.dart';
import 'surah_test_page.dart';

/// Names of the surahs, as the collection writes them.
Future<Map<int, String>> _surahNames(QuizServices services) async => {
  for (final surah in (await services.collection!())?.surahs ?? const [])
    surah.surah: surah.name,
};

/// FunEpreuveQ1 and FunEpreuveQ2, and what each answer lets discover.
class SurahTestGamePage extends StatelessWidget {
  static const String routeName = '/quiz-epreuve-jeu';

  const SurahTestGamePage({super.key, required this.part, this.services});

  final SurahTestPart part;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    final tests = services.surahTests!;
    return QuizLoading<_TestResources>(
      load: () async => _TestResources(
        session: await tests.start(part),
        resources: await services.resources(),
        names: await _surahNames(services),
        french: (await tests.epreuve.catalog()).frenchVerses,
        seen: (await tests.repository.discoveredVerses()).keys.toSet(),
      ),
      builder: (context, value, _) => BlocProvider(
        create: (_) => QuizGameCubit(
          value.session,
          record: services.recordAnswer,
          saveHelp: services.saveHelp,
          clock: services.clock,
        ),
        child: _SurahTestGame(part: part, value: value, services: services),
      ),
    );
  }
}

class _TestResources {
  const _TestResources({
    required this.session,
    required this.resources,
    required this.names,
    required this.french,
    required this.seen,
  });

  final QuizSession session;
  final QuizResources resources;
  final Map<int, String> names;
  final Map<String, String> french;

  /// Verses discovered before this game was opened.
  final Set<String> seen;
}

class _SurahTestGame extends StatefulWidget {
  const _SurahTestGame({
    required this.part,
    required this.value,
    required this.services,
  });

  final SurahTestPart part;
  final _TestResources value;
  final QuizServices services;

  @override
  State<_SurahTestGame> createState() => _SurahTestGameState();
}

class _SurahTestGameState extends State<_SurahTestGame> {
  /// Verses seen before the question on screen.
  late final Set<String> _seen = {...widget.value.seen};
  late final _audio = widget.services.surahTests!.audio();

  QuizTexts get _texts => widget.value.resources.texts;

  String _name(int surah) =>
      widget.value.names[surah] ?? quran.getSurahName(surah);

  static List<String> _refs(QuizItem item) =>
      (item.context['choice_refs'] ?? '').split(',');

  @override
  void dispose() {
    _audio?.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final resources = widget.value.resources;
    return BlocListener<QuizGameCubit, QuizGameState>(
      listenWhen: (previous, current) =>
          previous.phase != current.phase &&
          current.phase == QuizGamePhase.finished,
      listener: (context, state) => Navigator.of(context).pushReplacementNamed(
        SurahTestEndPage.routeName,
        arguments: SurahTestEndArguments(state.session),
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmQuit(context);
        },
        child: QuizQuestionView(
          texts: _texts,
          verses: resources.verses,
          chrome: QuizQuestionChrome(
            helpsEnabled: false,
            vibrations: resources.vibrations,
            cardLabel: (_) => _texts.of(QuizTextKeys.epreuveCarte, {
              'sourate': _name(widget.part.surah),
            }),
            cardArabic: (item) => quran.getSurahNameArabic(item.link.surah),
            cardLead: _verse,
            resultBody: _result,
          ),
          onClose: () => _confirmQuit(context),
        ),
      ),
    );
  }

  /// The verse asked about: in Arabic (format A) or its translation.
  Widget _verse(BuildContext context, QuizItem item) {
    final c = QuizColors.of(context);
    final link = item.link;
    if (item.context['format'] == 'A') {
      return SizedBox(
        width: double.infinity,
        child: Text(
          quran.getVerse(link.surah, link.ayah),
          textDirection: TextDirection.rtl,
          textAlign: TextAlign.right,
          style: QuizTextStyles.arabic(size: 26, color: c.ink),
        ),
      );
    }
    return Text(
      '«\u00a0${widget.value.french['${link.surah}:${link.ayah}'] ?? ''}\u00a0»',
      style: QuizTextStyles.poppins(size: 15.5, color: c.inkBody, height: 1.5),
    );
  }

  /// FunEpreuveQ1Res, FunEpreuveQ2Res: the verse, then the other two.
  Widget _result(BuildContext context, QuizGameState state, QuizItem item) {
    final c = QuizColors.of(context);
    final right = state.outcome?.isCorrect ?? false;
    final refs = _refs(item);
    final others = [
      for (var i = 0; i < refs.length; i++)
        if (i != item.correctIndex) i,
    ];
    final fresh = others.where((i) => !_seen.contains(refs[i])).length;
    final last = state.session.current == null;

    Widget card(int i) {
      final numbers = refs[i].split(':').map(int.parse).toList();
      final correct = i == item.correctIndex;
      final chosen = i == state.chosenIndex;
      return Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: SurahTestVerseCard(
          key: ValueKey('verse-${refs[i]}'),
          surah: numbers[0],
          ayah: numbers[1],
          reference: '${_name(numbers[0])} · ${refs[i]}',
          french: widget.value.french[refs[i]] ?? '',
          texts: _texts,
          audio: _audio,
          tone: correct
              ? SurahTestVerseTone.right
              : chosen
              ? SurahTestVerseTone.wrong
              : SurahTestVerseTone.plain,
          badges: [
            if (correct)
              (
                _texts.of(QuizTextKeys.epreuveBonneReponse),
                c.success,
                c.surface,
              ),
            if (!correct && !_seen.contains(refs[i]))
              (_texts.of(QuizTextKeys.epreuveNouveau), c.gold, c.goldInk),
            if (!correct && chosen)
              (_texts.of(QuizTextKeys.epreuveTonChoix), c.error, c.surface),
          ],
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            key: ValueKey('result-${item.questionId}'),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: right ? c.successBackground : c.errorBackground,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: right ? c.success : c.error,
                      child: Icon(
                        right ? Icons.check_rounded : Icons.close_rounded,
                        color: c.surface,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _texts.of(
                              right
                                  ? QuizTextKeys.epreuveResultatBon
                                  : QuizTextKeys.epreuveResultatFaux,
                            ),
                            style: QuizTextStyles.poppins(
                              size: 20,
                              weight: FontWeight.w700,
                              color: right ? c.onSuccess : c.onError,
                            ),
                          ),
                          Text(
                            right
                                ? _texts.of(
                                    QuizTextKeys.epreuveResultatBonTexte,
                                    {
                                      'sourate': _name(item.link.surah),
                                      'n': item.link.ayah,
                                    },
                                  )
                                : _texts.of(
                                    QuizTextKeys.epreuveResultatFauxTexte,
                                    {'lettre': 'ABC'[item.correctIndex]},
                                  ),
                            style: QuizTextStyles.poppins(
                              size: 13.5,
                              weight: FontWeight.w600,
                              color: right ? c.onSuccess : c.onError,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              card(item.correctIndex),
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 6, 0, 12),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: 8,
                  children: [
                    Text(
                      _texts.of(QuizTextKeys.epreuveAutresVersets),
                      style: QuizTextStyles.poppins(
                        size: 15,
                        weight: FontWeight.w700,
                        color: c.ink,
                      ),
                    ),
                    if (fresh > 0)
                      Text(
                        fresh == 1
                            ? _texts.of(QuizTextKeys.epreuveVersetsPlusUn)
                            : _texts.of(QuizTextKeys.epreuveVersetsPlus, {
                                'n': fresh,
                              }),
                        style: QuizTextStyles.poppins(
                          size: 13,
                          weight: FontWeight.w700,
                          color: c.onHint,
                        ),
                      ),
                  ],
                ),
              ),
              // The one chosen by mistake first.
              for (final i in others)
                if (i == state.chosenIndex) card(i),
              for (final i in others)
                if (i != state.chosenIndex) card(i),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            8,
            20,
            16 + MediaQuery.paddingOf(context).bottom,
          ),
          child: SizedBox(
            width: double.infinity,
            child: QuizPrimaryButton(
              key: const ValueKey('test-next'),
              label: _texts.of(
                last
                    ? QuizTextKeys.epreuveVoirResultat
                    : QuizTextKeys.epreuveSuivante,
              ),
              onPressed: () {
                _audio?.stop();
                _seen.addAll(refs);
                context.read<QuizGameCubit>().next();
              },
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmQuit(BuildContext context) async {
    final session = context.read<QuizGameCubit>().state.session;
    final stop = await showQuizSheetForQuit(context, session, _texts);
    if (stop == true && context.mounted) Navigator.of(context).pop();
  }
}

/// The end of a test: FunEpreuveFin with the medal, a part passed, or
/// FunEpreuveRate.
class SurahTestEndPage extends StatelessWidget {
  static const String routeName = '/quiz-epreuve-fin';

  const SurahTestEndPage({super.key, required this.session, this.services});

  final QuizSession session;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    final tests = services.surahTests!;
    final part = SurahTestPart.parse(session.ref);
    return QuizLoading<_EndData>(
      load: () async {
        final seen = await tests.repository.discoveredVerses();
        return _EndData(
          test: await tests.load(part.surah),
          part: part,
          score: session.correctAnswers,
          total: session.activeItemIndices.length,
          passScore: SurahTestRules.passScore(
            (session.context['threshold'] as num?)?.toDouble() ?? 0.8,
            session.activeItemIndices.length,
          ),
          mistakes: LoadSurahTestMistakesUseCase.mistakesOf(session),
          discovered: seen.values
              .where((at) => !at.isBefore(session.createdAt))
              .length,
          french: (await tests.epreuve.catalog()).frenchVerses,
          texts: await services.textsRepository.texts(),
        );
      },
      builder: (context, data, _) => !data.passed
          ? _Failed(data: data)
          : data.test.medalAt != null
          ? _MedalWon(data: data)
          : _PartPassed(data: data),
    );
  }
}

class _EndData {
  const _EndData({
    required this.test,
    required this.part,
    required this.score,
    required this.total,
    required this.passScore,
    required this.mistakes,
    required this.discovered,
    required this.french,
    required this.texts,
  });

  final SurahTestOverview test;
  final SurahTestPart part;
  final int score;
  final int total;
  final int passScore;
  final List<int> mistakes;
  final int discovered;
  final Map<String, String> french;
  final QuizTexts texts;

  bool get passed => score >= passScore;

  String get discoveredText => discovered == 1
      ? texts.of(QuizTextKeys.epreuveDecouvertsUn)
      : texts.of(QuizTextKeys.epreuveDecouverts, {'n': discovered});
}

void _backToCollection(BuildContext context) => Navigator.of(context).popUntil(
  (route) =>
      route.isFirst ||
      route.settings.name == CollectionPage.routeName ||
      route.settings.name == MedalsPage.routeName ||
      route.settings.name == QuizHomePage.routeName,
);

class _Chips extends StatelessWidget {
  const _Chips({required this.data});

  final _EndData data;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final count = data.mistakes.length;
    Widget chip(String text, Color background, Color ink) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: QuizTextStyles.poppins(
          size: 13,
          weight: FontWeight.w700,
          color: ink,
        ),
      ),
    );
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        if (data.discovered > 0)
          chip(data.discoveredText, c.surface, c.greenDark),
        if (count > 0)
          chip(
            count == 1
                ? data.texts.of(QuizTextKeys.epreuveARevoirUn)
                : data.texts.of(QuizTextKeys.epreuveARevoir, {'n': count}),
            c.errorBackground,
            c.onError,
          ),
      ],
    );
  }
}

/// FunEpreuveFin.
class _MedalWon extends StatelessWidget {
  const _MedalWon({required this.data});

  final _EndData data;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final texts = data.texts;
    final surah = data.part.surah;
    return Scaffold(
      backgroundColor: c.background,
      body: MedalRays(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close_rounded, color: c.ink),
                  tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Column(
                    children: [
                      const SizedBox(height: 30),
                      MedalCoin(
                        arabic: quran.getSurahNameArabic(surah),
                        number: surah,
                      ),
                      const SizedBox(height: 24),
                      Text(
                        texts
                            .of(QuizTextKeys.bilansEpreuveReussieTitre)
                            .toUpperCase(),
                        textAlign: TextAlign.center,
                        style: QuizTextStyles.poppins(
                          size: 12.5,
                          weight: FontWeight.w700,
                          letterSpacing: 1.2,
                          color: c.onGold,
                        ),
                      ),
                      Text(
                        '${data.test.name} · $surah',
                        textAlign: TextAlign.center,
                        style: QuizTextStyles.poppins(
                          size: 30,
                          weight: FontWeight.w800,
                          color: c.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        texts.of(QuizTextKeys.bilansEpreuveReussieTexte, {
                          'score': data.score,
                          'total': data.total,
                        }),
                        textAlign: TextAlign.center,
                        style: QuizTextStyles.poppins(
                          size: 15,
                          height: 1.5,
                          color: c.inkBody,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _Chips(data: data),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    QuizPrimaryButton(
                      key: const ValueKey('test-back'),
                      label: texts.of(QuizTextKeys.epreuveRetourCollection),
                      onPressed: () => _backToCollection(context),
                    ),
                    const SizedBox(height: 6),
                    QuizTextButton(
                      label: texts.of(QuizTextKeys.partagePartager),
                      color: c.green,
                      onPressed: () => Navigator.of(context).pushNamed(
                        MedalSharePage.routeName,
                        arguments: MedalArguments.surah(surah),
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

/// A part passed, before the medal.
class _PartPassed extends StatelessWidget {
  const _PartPassed({required this.data});

  final _EndData data;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final texts = data.texts;
    final parts = data.test.parts;
    final number = parts.indexWhere((p) => p.part == data.part) + 1;
    final passed = data.test.passedCount;
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(24, 40, 24, 12),
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 48,
                      backgroundColor: c.success,
                      child: Icon(
                        Icons.check_rounded,
                        size: 56,
                        color: c.surface,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    texts.of(QuizTextKeys.epreuvePartieReussieTitre, {
                      'n': number,
                    }),
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(
                      size: 26,
                      weight: FontWeight.w800,
                      color: c.ink,
                    ),
                  ),
                  Text(
                    texts.of(QuizTextKeys.epreuvePartieReussieTexte, {
                      'score': data.score,
                      'total': data.total,
                    }),
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(size: 15, color: c.inkBody),
                  ),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(5),
                    child: LinearProgressIndicator(
                      value: parts.isEmpty ? 0 : passed / parts.length,
                      minHeight: 10,
                      color: c.goldDeep,
                      backgroundColor: c.track,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    texts.of(
                      passed <= 1
                          ? QuizTextKeys.epreuvePartiesFaitesUne
                          : QuizTextKeys.epreuvePartiesFaites,
                      {'n': passed, 'total': parts.length},
                    ),
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(
                      size: 14,
                      weight: FontWeight.w600,
                      color: c.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _Chips(data: data),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
              child: SizedBox(
                width: double.infinity,
                child: QuizPrimaryButton(
                  key: const ValueKey('test-parts'),
                  label: texts.of(QuizTextKeys.epreuveVoirParties),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// FunEpreuveRate.
class _Failed extends StatelessWidget {
  const _Failed({required this.data});

  final _EndData data;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final texts = data.texts;
    final surah = data.part.surah;
    return Scaffold(
      backgroundColor: c.background,
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                Container(
                  decoration: BoxDecoration(
                    color: c.errorBackground,
                    borderRadius: const BorderRadius.vertical(
                      bottom: Radius.circular(28),
                    ),
                  ),
                  child: SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 8, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerLeft,
                            child: IconButton(
                              onPressed: () => Navigator.of(context).pop(),
                              icon: Icon(Icons.close_rounded, color: c.onError),
                              tooltip: MaterialLocalizations.of(
                                context,
                              ).closeButtonTooltip,
                            ),
                          ),
                          Text(
                            texts.of(QuizTextKeys.epreuveScore, {
                              'n': data.score,
                              'total': data.total,
                            }),
                            textAlign: TextAlign.center,
                            style: QuizTextStyles.poppins(
                              size: 44,
                              weight: FontWeight.w800,
                              color: c.onError,
                            ),
                          ),
                          Text(
                            texts.of(QuizTextKeys.bilansEpreuveRateeTitre),
                            textAlign: TextAlign.center,
                            style: QuizTextStyles.poppins(
                              size: 24,
                              weight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: Text(
                              texts.of(QuizTextKeys.bilansEpreuveRateeTexte, {
                                'seuil': data.passScore,
                              }),
                              textAlign: TextAlign.center,
                              style: QuizTextStyles.poppins(
                                size: 14.5,
                                color: c.onError,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (data.discovered > 0) ...[
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: c.hintBackground,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            data.discoveredText,
                            style: QuizTextStyles.poppins(
                              size: 14,
                              weight: FontWeight.w700,
                              color: c.onHint,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Text(
                        texts.of(QuizTextKeys.epreuveRates),
                        style: QuizTextStyles.poppins(
                          size: 15,
                          weight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                      for (final ayah in data.mistakes)
                        Container(
                          margin: const EdgeInsets.only(top: 10),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: c.errorBackground,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  texts.of(QuizTextKeys.epreuveVersetCourt, {
                                    'n': ayah,
                                  }),
                                  style: QuizTextStyles.poppins(
                                    size: 13,
                                    weight: FontWeight.w700,
                                    color: c.onError,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  '«\u00a0${data.french['$surah:$ayah'] ?? ''}\u00a0»',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: QuizTextStyles.poppins(
                                    size: 13.5,
                                    color: c.inkBody,
                                  ),
                                ),
                              ),
                            ],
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
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: QuizPrimaryButton(
                  key: const ValueKey('test-review'),
                  label: texts.of(QuizTextKeys.epreuveRevoirErreurs),
                  tone: QuizButtonTone.error,
                  onPressed: () => Navigator.of(context).pushReplacementNamed(
                    SurahTestReviewPage.routeName,
                    arguments: SurahTestArguments(data.part),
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
