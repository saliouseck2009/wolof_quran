import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_features.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/usecases/quiz/challenge_usecases.dart';
import '../../../domain/usecases/quiz/collection_usecases.dart';
import '../../widgets/quiz/medal_coin.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'challenge_game_page.dart';
import 'quiz_home_page.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

/// FunDefiFin.
class ChallengeEndPage extends StatelessWidget {
  static const String routeName = '/quiz-defi-fin';

  const ChallengeEndPage({super.key, required this.session, this.services});

  final QuizSession session;
  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(QuizTexts, List<CollectedSurah>)>(
      load: () async {
        final shown = QuizFeatures(
          await services.rules.rules(),
        ).isAvailable(QuizFeature.collection);
        final collection = shown ? await services.collection?.call() : null;
        return (
          await services.textsRepository.texts(),
          collection == null
              ? const <CollectedSurah>[]
              : ChallengeGame.of(session).completedSince(collection),
        );
      },
      builder: (context, value, _) => _EndView(
        game: ChallengeGame.of(session),
        texts: value.$1,
        surahs: value.$2,
      ),
    );
  }
}

class _EndView extends StatelessWidget {
  const _EndView({
    required this.game,
    required this.texts,
    required this.surahs,
  });

  final ChallengeGame game;
  final QuizTexts texts;

  /// Completed by this game.
  final List<CollectedSurah> surahs;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final missed = game.missed;
    final played = game.session.answers.length;
    final average = game.averageTime;
    return Scaffold(
      backgroundColor: c.background,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: c.statusBar,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _header(c),
                  QuizColumn(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _Figure(
                                value: '$played',
                                label: texts.of(
                                  played == 1
                                      ? QuizTextKeys.defiFinJouee
                                      : QuizTextKeys.defiFinJouees,
                                ),
                                color: c.green,
                              ),
                              if (average != null) ...[
                                const SizedBox(width: 10),
                                _Figure(
                                  value: texts.of(QuizTextKeys.defiSecondes, {
                                    'n': max(
                                      1,
                                      (average.inMilliseconds / 1000).round(),
                                    ),
                                  }),
                                  label: texts.of(QuizTextKeys.defiFinMoyenne),
                                  color: c.onGold,
                                ),
                              ],
                            ],
                          ),
                        ),
                        for (final surah in surahs) ...[
                          const SizedBox(height: 10),
                          _Line(
                            icon: Icons.grid_view_rounded,
                            title: texts.of(QuizTextKeys.defiFinSourate, {
                              'sourate': surah.name,
                            }),
                          ),
                        ],
                        if (missed.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            missed.length == 1
                                ? texts.of(QuizTextKeys.defiFinErreur)
                                : texts.of(QuizTextKeys.defiFinErreurs, {
                                    'n': missed.length,
                                  }),
                            style: QuizTextStyles.poppins(
                              size: 14,
                              weight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                          for (final item in missed) ...[
                            const SizedBox(height: 10),
                            _Line(
                              icon: Icons.replay_rounded,
                              text: frenchSpaces(item.question),
                              title: item.correctChoice.text,
                            ),
                          ],
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: QuizColumn(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    QuizPrimaryButton(
                      key: const ValueKey('defi-again'),
                      icon: Icons.replay_rounded,
                      label: texts.of(QuizTextKeys.devineRejouer),
                      onPressed: () =>
                          Navigator.of(context).pushReplacementNamed(
                            ChallengeGamePage.routeName,
                            arguments: ChallengeGameArguments(
                              mode: game.mode,
                              theme: game.theme,
                              timer: game.timerSeconds != null,
                            ),
                          ),
                    ),
                    QuizTextButton(
                      key: const ValueKey('defi-home'),
                      label: texts.of(QuizTextKeys.bilansRetourQuiz),
                      color: c.green,
                      onPressed: () => Navigator.of(context).popUntil(
                        (route) =>
                            route.isFirst ||
                            route.settings.name == QuizHomePage.routeName,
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
  }

  Widget _header(QuizColors c) {
    final record = game.isNewRecord;
    final celebrated = record || game.wentThrough;
    final previous = game.record == 0
        ? ''
        : ' · ${texts.of(record ? QuizTextKeys.defiFinAncien : QuizTextKeys.defiFinRecord, {'n': game.record})}';
    final content = Column(
      children: [
        Icon(Icons.emoji_events_rounded, size: 72, color: c.goldStroke),
        const SizedBox(height: 10),
        Text(
          texts.of(
            game.wentThrough
                ? QuizTextKeys.defiFinTout
                : record
                ? QuizTextKeys.defiFinNouveauRecord
                : QuizTextKeys.defiFinTitre,
          ),
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(
            size: 13,
            weight: FontWeight.w700,
            letterSpacing: 1.2,
            color: c.onGold,
          ),
        ),
        Text(
          '${game.score}',
          key: const ValueKey('defi-score'),
          style: QuizTextStyles.poppins(
            size: 64,
            weight: FontWeight.w800,
            height: 1.15,
            color: c.brownInk,
          ),
        ),
        Text(
          '${texts.of(game.score < 2 ? QuizTextKeys.defiFinScoreUn : QuizTextKeys.defiFinScore)}$previous',
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(size: 15, color: c.brownInk),
        ),
      ],
    );
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [celebrated ? c.goldHeader : c.halo, c.background],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: QuizColumn(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
          child: celebrated
              ? SurahConfetti(child: content)
              : SizedBox(width: double.infinity, child: content),
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure({
    required this.value,
    required this.label,
    required this.color,
  });

  final String value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: QuizTextStyles.poppins(
                size: 21,
                weight: FontWeight.w800,
                color: color,
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 12.5, color: c.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.title, this.text});

  final IconData icon;
  final String? text;
  final String title;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: c.goldStroke),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (text case final text?)
                  Text(
                    text,
                    style: QuizTextStyles.poppins(
                      size: 13,
                      color: c.inkSecondary,
                    ),
                  ),
                Text(
                  title,
                  style: QuizTextStyles.poppins(
                    size: 14,
                    weight: FontWeight.w700,
                    color: c.ink,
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
