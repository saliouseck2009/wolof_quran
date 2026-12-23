import 'package:flutter/material.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/surah_test.dart';
import '../../../domain/usecases/quiz/surah_test_usecases.dart';
import '../../widgets/quiz/quiz_status_bar.dart';
import '../../widgets/quiz/medal_coin.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../../widgets/quiz/surah_test_verse_card.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';
import 'surah_test_game_page.dart';

/// FunEpreuve, or FunEpreuveParts for a long surah.
class SurahTestPage extends StatelessWidget {
  static const String routeName = '/quiz-epreuve';

  const SurahTestPage({super.key, required this.surah, this.services});

  final int surah;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(SurahTestOverview, QuizTexts)>(
      reloadOnReturn: true,
      load: () async => (
        await services.surahTests!.load(surah),
        await services.textsRepository.texts(),
      ),
      builder: (context, value, _) {
        final (test, texts) = value;
        void open(SurahTestPartStatus part) {
          Navigator.of(context).pushNamed(
            part.reviewPending
                ? SurahTestReviewPage.routeName
                : SurahTestGamePage.routeName,
            arguments: SurahTestArguments(part.part),
          );
        }

        return test.parts.length == 1
            ? _WholeTest(test: test, texts: texts, open: open)
            : _PartsTest(test: test, texts: texts, open: open);
      },
    );
  }
}

class _WholeTest extends StatelessWidget {
  const _WholeTest({
    required this.test,
    required this.texts,
    required this.open,
  });

  final SurahTestOverview test;
  final QuizTexts texts;
  final void Function(SurahTestPartStatus part) open;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final part = test.parts.single;
    final all = part.passScore == part.questionCount;
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: c.ink,
        title: Text(
          texts.of(QuizTextKeys.epreuveTitre),
          style: QuizTextStyles.poppins(
            size: 18,
            weight: FontWeight.w700,
            color: c.ink,
          ),
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: QuizLayout.padding(
                context,
                const EdgeInsets.fromLTRB(20, 8, 20, 12),
                safeSides: true,
              ),
              children: [
                ClipRect(
                  child: MedalRays(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: MedalCoin(
                          arabic: quran.getSurahNameArabic(test.surah),
                          number: test.surah,
                          size: 130,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  texts.of(
                    test.medalAt == null
                        ? QuizTextKeys.epreuveAGagner
                        : QuizTextKeys.bilansMedailleObtenue,
                  ),
                  textAlign: TextAlign.center,
                  style: QuizTextStyles.poppins(
                    size: 12.5,
                    weight: FontWeight.w700,
                    letterSpacing: 1,
                    color: c.onGold,
                  ),
                ),
                Text(
                  test.name,
                  textAlign: TextAlign.center,
                  style: QuizTextStyles.poppins(
                    size: 28,
                    weight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  all
                      ? texts.of(QuizTextKeys.epreuveRegleToutes, {
                          'n': part.questionCount,
                        })
                      : texts.of(QuizTextKeys.epreuveRegle, {
                          'n': part.questionCount,
                          'seuil': part.passScore,
                        }),
                  textAlign: TextAlign.center,
                  style: QuizTextStyles.poppins(
                    size: 15,
                    color: c.inkBody,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 16),
                for (final (sign, title, text) in [
                  (
                    QuizTextKeys.epreuveFormatArabeSigne,
                    QuizTextKeys.epreuveFormatArabe,
                    QuizTextKeys.epreuveFormatArabeTexte,
                  ),
                  (
                    QuizTextKeys.epreuveFormatTraductionSigne,
                    QuizTextKeys.epreuveFormatTraduction,
                    QuizTextKeys.epreuveFormatTraductionTexte,
                  ),
                ])
                  _FormatTile(
                    sign: texts.of(sign),
                    title: texts.of(title),
                    text: texts.of(text),
                  ),
                const SizedBox(height: 4),
                Text(
                  texts.of(QuizTextKeys.epreuveSansAide),
                  textAlign: TextAlign.center,
                  style: QuizTextStyles.poppins(
                    size: 13,
                    color: c.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: QuizColumn(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: QuizPrimaryButton(
                  key: const ValueKey('test-start'),
                  label: texts.of(
                    part.inProgress
                        ? QuizTextKeys.epreuveReprendre
                        : part.reviewPending
                        ? QuizTextKeys.epreuveRevoirErreurs
                        : part.result == null
                        ? QuizTextKeys.epreuveCommencer
                        : QuizTextKeys.epreuveRepasser,
                  ),
                  onPressed: () => open(part),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormatTile extends StatelessWidget {
  const _FormatTile({
    required this.sign,
    required this.title,
    required this.text,
  });

  final String sign;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 44,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: c.greenLight,
              borderRadius: BorderRadius.circular(12),
            ),
            child: FittedBox(
              child: Text(
                sign,
                textDirection: TextDirection.ltr,
                style: QuizTextStyles.poppins(
                  weight: FontWeight.w700,
                  color: c.green,
                ),
              ),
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
                    size: 15,
                    weight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
                Text(
                  text,
                  style: QuizTextStyles.poppins(
                    size: 13,
                    color: c.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PartsTest extends StatelessWidget {
  const _PartsTest({
    required this.test,
    required this.texts,
    required this.open,
  });

  final SurahTestOverview test;
  final QuizTexts texts;
  final void Function(SurahTestPartStatus part) open;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final passed = test.passedCount;
    return Scaffold(
      backgroundColor: c.background,
      body: QuizStatusBar(
        color: c.greenHeader,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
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
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        texts.of(
                                          QuizTextKeys.epreuvePartiesTitre,
                                          {'n': test.parts.length},
                                        ),
                                        style: QuizTextStyles.poppins(
                                          size: 12.5,
                                          weight: FontWeight.w700,
                                          color: c.goldSoft,
                                        ),
                                      ),
                                      Text(
                                        test.name,
                                        style: QuizTextStyles.poppins(
                                          size: 26,
                                          weight: FontWeight.w700,
                                          color: c.onFill,
                                        ),
                                      ),
                                      Text(
                                        texts.of(
                                          QuizTextKeys.epreuvePartiesSourate,
                                          {
                                            'n': test.surah,
                                            'versets': test.verseCount,
                                          },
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
                                      quran.getSurahNameArabic(test.surah),
                                      textDirection: TextDirection.rtl,
                                      style: QuizTextStyles.arabic(
                                        size: 50,
                                        color: c.goldSoft,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: LinearProgressIndicator(
                                value: passed / test.parts.length,
                                minHeight: 8,
                                color: c.gold,
                                backgroundColor: c.onFill.withValues(
                                  alpha: 0.2,
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              texts.of(
                                passed <= 1
                                    ? QuizTextKeys.epreuvePartiesFaitesUne
                                    : QuizTextKeys.epreuvePartiesFaites,
                                {'n': passed, 'total': test.parts.length},
                              ),
                              style: QuizTextStyles.poppins(
                                size: 13.5,
                                color: c.onFill,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            QuizColumn(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, part) in test.parts.indexed)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _PartTile(
                        number: i + 1,
                        part: part,
                        texts: texts,
                        onTap: () => open(part),
                      ),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    texts.of(QuizTextKeys.epreuvePartiesRegle, {
                      'n': test.parts.first.questionCount,
                      'seuil': test.parts.first.passScore,
                    }),
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(
                      size: 13,
                      color: c.inkSecondary,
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

class _PartTile extends StatelessWidget {
  const _PartTile({
    required this.number,
    required this.part,
    required this.texts,
    required this.onTap,
  });

  final int number;
  final SurahTestPartStatus part;
  final QuizTexts texts;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final done = part.passed && !part.inProgress;
    return Semantics(
      button: true,
      child: GestureDetector(
        key: ValueKey('part-$number'),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 58),
          padding: const EdgeInsets.all(12),
          decoration: quizCardDecoration(c),
          child: Row(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: done ? c.success : c.gold,
                child: done
                    ? Icon(Icons.check_rounded, size: 20, color: c.onFill)
                    : Text(
                        '$number',
                        textScaler: TextScaler.noScaling,
                        style: QuizTextStyles.poppins(
                          size: 15,
                          weight: FontWeight.w700,
                          color: c.goldInk,
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  texts.of(QuizTextKeys.epreuvePartie, {
                    'n': number,
                    'debut': part.part.start,
                    'fin': part.part.end,
                  }),
                  style: QuizTextStyles.poppins(
                    size: 14.5,
                    weight: FontWeight.w600,
                    color: c.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                texts.of(
                  part.inProgress
                      ? QuizTextKeys.epreuvePartieReprendre
                      : done
                      ? QuizTextKeys.epreuvePartieReussie
                      : part.reviewPending
                      ? QuizTextKeys.epreuvePartieRevoir
                      : QuizTextKeys.epreuvePartiePasser,
                ),
                style: QuizTextStyles.poppins(
                  size: 13.5,
                  weight: FontWeight.w700,
                  color: done ? c.onSuccess : c.green,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// « Revoir mes erreurs »: the verses missed, one by one, then the test
/// can be taken again.
class SurahTestReviewPage extends StatefulWidget {
  static const String routeName = '/quiz-epreuve-erreurs';

  const SurahTestReviewPage({super.key, required this.part, this.services});

  final SurahTestPart part;
  final QuizServices? services;

  @override
  State<SurahTestReviewPage> createState() => _SurahTestReviewPageState();
}

class _SurahTestReviewPageState extends State<SurahTestReviewPage> {
  late final QuizServices _services =
      widget.services ?? QuizServices.registered;
  late final _audio = _services.surahTests!.audio();
  int _index = 0;

  @override
  void dispose() {
    _audio?.stop();
    super.dispose();
  }

  Future<void> _finish(BuildContext context, {required bool again}) async {
    final navigator = Navigator.of(context);
    await _services.surahTests!.repository.markReviewed(widget.part);
    if (!mounted) return;
    if (again) {
      await navigator.pushReplacementNamed(
        SurahTestGamePage.routeName,
        arguments: SurahTestArguments(widget.part),
      );
    } else {
      navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final tests = _services.surahTests!;
    return QuizLoading<(List<int>, String, Map<String, String>, QuizTexts)>(
      load: () async => (
        await tests.mistakes(widget.part),
        (await tests.load(widget.part.surah)).name,
        (await tests.epreuve.catalog()).frenchVerses,
        await _services.textsRepository.texts(),
      ),
      builder: (context, value, _) {
        final c = QuizColors.of(context);
        final (mistakes, name, french, texts) = value;
        final surah = widget.part.surah;
        final last = _index >= mistakes.length - 1;
        return Scaffold(
          backgroundColor: c.background,
          appBar: AppBar(
            backgroundColor: c.background,
            surfaceTintColor: Colors.transparent,
            foregroundColor: c.ink,
            title: Text(
              texts.of(QuizTextKeys.epreuveRevisionTitre),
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
                    texts.of(QuizTextKeys.epreuveRevisionCompteur, {
                      'n': _index + 1,
                      'total': mistakes.length,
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
                  key: ValueKey('mistake-$_index'),
                  padding: QuizLayout.padding(
                    context,
                    const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    safeSides: true,
                  ),
                  children: [
                    Text(
                      texts.of(QuizTextKeys.epreuveRevisionTexte),
                      style: QuizTextStyles.poppins(
                        size: 14,
                        color: c.inkSecondary,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (mistakes.isNotEmpty)
                      SurahTestVerseCard(
                        key: ValueKey('verse-${mistakes[_index]}'),
                        surah: surah,
                        ayah: mistakes[_index],
                        reference: '$name · $surah:${mistakes[_index]}',
                        french: french['$surah:${mistakes[_index]}'] ?? '',
                        texts: texts,
                        audio: _audio,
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
                        key: const ValueKey('review-next'),
                        label: texts.of(
                          last
                              ? QuizTextKeys.epreuveRepasser
                              : QuizTextKeys.epreuveRevisionSuivant,
                        ),
                        onPressed: () {
                          _audio?.stop();
                          if (last) {
                            _finish(context, again: true);
                          } else {
                            setState(() => _index++);
                          }
                        },
                      ),
                      if (last)
                        QuizTextButton(
                          label: texts.of(QuizTextKeys.epreuvePlusTard),
                          onPressed: () => _finish(context, again: false),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
