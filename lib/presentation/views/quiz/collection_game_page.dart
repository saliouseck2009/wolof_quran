import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_features.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/entities/quiz/surah_facts_catalog.dart';
import '../../../domain/usecases/quiz/collection_usecases.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/medal_coin.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'collection_page.dart';
import 'manche_page.dart';
import 'quick_round_page.dart';
import 'quiz_loading.dart';
import 'quiz_question_view.dart';
import 'quiz_services.dart';
import 'surah_test_page.dart';

/// FunCollQ: a training on ten surahs, then the summary of a quick round.
class CollectionGamePage extends StatelessWidget {
  static const String routeName = '/quiz-collection-jeu';

  const CollectionGamePage({super.key, this.surah, this.services});

  /// Starts with the missing fact of this surah.
  final int? surah;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(QuizSession, QuizResources, SurahCollection)>(
      load: () async => (
        await services.startCollection!(surah: surah),
        await services.resources(),
        (await services.collection!())!,
      ),
      builder: (context, value, _) {
        final (session, resources, collection) = value;
        return BlocProvider(
          create: (_) => QuizGameCubit(
            session,
            record: services.recordAnswer,
            saveHelp: services.saveHelp,
            clock: services.clock,
          ),
          child: _CollectionGame(
            resources: resources,
            collection: collection,
            services: services,
            resumable: surah == null,
          ),
        );
      },
    );
  }
}

class _CollectionGame extends StatefulWidget {
  const _CollectionGame({
    required this.resources,
    required this.collection,
    required this.services,
    required this.resumable,
  });

  /// A training started from a surah's page always starts again with its
  /// missing fact: leaving it promises no resume.
  final bool resumable;

  final QuizResources resources;
  final SurahCollection collection;
  final QuizServices services;

  @override
  State<_CollectionGame> createState() => _CollectionGameState();
}

class _CollectionGameState extends State<_CollectionGame> {
  /// As it was before the question on screen.
  late SurahCollection _collection = widget.collection;

  @override
  Widget build(BuildContext context) {
    final texts = widget.resources.texts;
    return BlocListener<QuizGameCubit, QuizGameState>(
      listenWhen: (previous, current) =>
          previous.phase != current.phase &&
          current.phase == QuizGamePhase.finished,
      listener: (context, state) => Navigator.of(context).pushReplacementNamed(
        QuickRoundEndPage.routeName,
        arguments: QuickRoundEndArguments(state.session),
      ),
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _confirmQuit(context, texts);
        },
        child: QuizQuestionView(
          texts: texts,
          verses: widget.resources.verses,
          chrome: QuizQuestionChrome(
            helpsEnabled: false,
            vibrations: widget.resources.vibrations,
            cardLabel: (state) => _label(state.item, texts),
            cardArabic: (item) => _arabic(item, texts),
            footer: (context, item) => _lastFact(item, texts),
            beforeNext: _showCompleted,
            // The surah as the questions write it.
            reference: (item) =>
                '${_collection.of(item.link.surah).name} · '
                '${item.link.surah}:${item.link.ayah}',
          ),
          onClose: () => _confirmQuit(context, texts),
        ),
      ),
    );
  }

  /// Never the answer: the number is not shown with « Quel est le
  /// numéro… », nor with a name to find from its meaning.
  String _label(QuizItem? item, QuizTexts texts) {
    if (item == null) return '';
    final (surah, kind) = surahFactOf(item);
    return switch (kind) {
      SurahFactKind.number => texts.of(QuizTextKeys.collectionQuestionNumero),
      SurahFactKind.name => texts.of(QuizTextKeys.collectionQuestionNom, {
        'n': surah,
      }),
      SurahFactKind.meaning => texts.of(QuizTextKeys.collectionQuestionSens),
    };
  }

  /// The Arabic name only when the question already names the surah.
  String _arabic(QuizItem item, QuizTexts texts) =>
      item.context['names_surah'] == 'true'
      ? quran.getSurahNameArabic(surahFactOf(item).$1)
      : texts.of(QuizTextKeys.collectionQuestionArabe);

  /// « Dernier savoir pour cette sourate ».
  Widget? _lastFact(QuizItem item, QuizTexts texts) {
    final (number, kind) = surahFactOf(item);
    final surah = _collection.of(number);
    if (surah.foundCount != surah.facts.length - 1 || surah.missing != kind) {
      return null;
    }
    final c = QuizColors.of(context);
    return Container(
      key: const ValueKey('last-fact'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.hintBackground,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          SurahFactDots(
            facts: surah.facts.values.toList(),
            found: c.onHint,
            missing: c.hintBorder,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  texts.of(QuizTextKeys.collectionDernierTitre),
                  style: QuizTextStyles.poppins(
                    size: 14,
                    weight: FontWeight.w700,
                    color: c.onHint,
                  ),
                ),
                Text(
                  texts.of(QuizTextKeys.collectionDernierTexte),
                  style: QuizTextStyles.poppins(size: 13, color: c.onHint),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// FunCollFin when the answer completed its surah.
  Future<void> _showCompleted(BuildContext context, QuizGameState state) async {
    final item = state.item;
    if (item == null || !(state.outcome?.isCorrect ?? false)) return;
    final (number, kind) = surahFactOf(item);
    final before = _collection.of(number);
    final after = (await widget.services.collection!())!;
    if (!mounted) return;
    setState(() => _collection = after);
    final surah = after.of(number);
    if (before.completed || !surah.completed) return;
    final testAvailable = QuizFeatures(
      await widget.services.rules.rules(),
    ).isAvailable(QuizFeature.surahTest);
    if (!context.mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: '/quiz-sourate-gagnee'),
        builder: (_) => SurahCompletedPage(
          surah: surah,
          found: kind,
          completedCount: after.completedCount,
          texts: widget.resources.texts,
          answered: state.session.position,
          total: state.session.queue.length,
          testAvailable: testAvailable,
        ),
      ),
    );
  }

  Future<void> _confirmQuit(BuildContext context, QuizTexts texts) async {
    if (!widget.resumable) return Navigator.of(context).pop();
    final session = context.read<QuizGameCubit>().state.session;
    final stop = await showQuizSheetForQuit(context, session, texts);
    if (stop == true && context.mounted) Navigator.of(context).pop();
  }
}

/// FunCollFin: a surah joins the collection.
class SurahCompletedPage extends StatelessWidget {
  const SurahCompletedPage({
    super.key,
    required this.surah,
    required this.found,
    required this.completedCount,
    required this.texts,
    required this.answered,
    required this.total,
    this.testAvailable = false,
  });

  /// « Gagner sa médaille » opens its test.
  final bool testAvailable;

  final CollectedSurah surah;

  /// The fact just found.
  final SurahFactKind found;
  final int completedCount;
  final QuizTexts texts;
  final int answered;
  final int total;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Scaffold(
      backgroundColor: c.background,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.light,
        child: Column(
          children: [
            Expanded(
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
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(28),
                      ),
                    ),
                    child: SafeArea(
                      bottom: false,
                      child: QuizColumn(
                        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
                        child: Column(
                          children: [
                            Text(
                              texts.of(QuizTextKeys.collectionFinNouvelle),
                              textAlign: TextAlign.center,
                              style: QuizTextStyles.poppins(
                                size: 13,
                                weight: FontWeight.w700,
                                color: c.goldSoft,
                                letterSpacing: 1,
                              ),
                            ),
                            const SizedBox(height: 14),
                            SurahConfetti(
                              child: _SurahBlock(surah: surah.surah),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              texts.of(
                                QuizTextKeys.bilansSourateCompleteTitre,
                                {'sourate': surah.name},
                              ),
                              textAlign: TextAlign.center,
                              style: QuizTextStyles.poppins(
                                size: 26,
                                weight: FontWeight.w700,
                                color: c.onFill,
                              ),
                            ),
                            Text(
                              texts.of(
                                QuizTextKeys.bilansSourateCompleteTexte,
                                {'n': surah.facts.length},
                              ),
                              textAlign: TextAlign.center,
                              style: QuizTextStyles.poppins(
                                size: 14,
                                color: c.onGreenSoft,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  QuizColumn(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final kind in surah.facts.keys)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: SurahFactTile(
                              title: surah.factTitle(texts, kind),
                              subtitle: surah.factFound(texts, kind),
                              found: true,
                              badge: kind == found
                                  ? texts.of(QuizTextKeys.collectionFinNouveau)
                                  : null,
                            ),
                          ),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: c.hintBackground,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                texts.of(QuizTextKeys.collectionFinVerset),
                                style: QuizTextStyles.poppins(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  color: c.onHint,
                                ),
                              ),
                              Text(
                                quran.getVerse(surah.surah, 1),
                                textDirection: TextDirection.rtl,
                                style: QuizTextStyles.arabic(
                                  size: 24,
                                  color: c.ink,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value:
                                      completedCount /
                                      SurahFactsCatalog.surahCount,
                                  minHeight: 8,
                                  color: c.goldDeep,
                                  backgroundColor: c.track,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              texts.of(QuizTextKeys.collectionFinCompte, {
                                'n': completedCount,
                                'total': SurahFactsCatalog.surahCount,
                              }),
                              style: QuizTextStyles.poppins(
                                size: 14,
                                weight: FontWeight.w700,
                                color: c.ink,
                              ),
                            ),
                          ],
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
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (testAvailable) ...[
                      QuizPrimaryButton(
                        key: const ValueKey('surah-completed-test'),
                        label: texts.of(QuizTextKeys.epreuveGagnerMedaille),
                        tone: QuizButtonTone.gold,
                        icon: Icons.workspace_premium_rounded,
                        onPressed: () => Navigator.of(context).pushNamed(
                          SurahTestPage.routeName,
                          arguments: SurahCardArguments(surah.surah),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    QuizPrimaryButton(
                      key: const ValueKey('surah-completed-continue'),
                      label: answered < total
                          ? texts.of(QuizTextKeys.collectionFinContinuer, {
                              'n': answered,
                              'total': total,
                            })
                          : texts.of(QuizTextKeys.collectionFinTerminer),
                      tone: testAvailable
                          ? QuizButtonTone.green
                          : QuizButtonTone.gold,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The gold block with the Arabic name and the number.
class _SurahBlock extends StatelessWidget {
  const _SurahBlock({required this.surah});

  final int surah;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      width: 150,
      height: 150,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.gold,
        borderRadius: BorderRadius.circular(32),
        boxShadow: [BoxShadow(color: c.goldShadow, offset: const Offset(0, 6))],
      ),
      child: Column(
        children: [
          Expanded(
            child: FittedBox(
              child: Text(
                quran.getSurahNameArabic(surah),
                textDirection: TextDirection.rtl,
                style: QuizTextStyles.arabic(size: 60, color: c.goldInk),
              ),
            ),
          ),
          Text(
            '$surah',
            textScaler: TextScaler.noScaling,
            style: QuizTextStyles.poppins(
              weight: FontWeight.w700,
              color: c.goldInk,
            ),
          ),
        ],
      ),
    );
  }
}
