import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/services/audio_coordinator.dart';
import '../../../core/services/quiz_recitation_player.dart';
import '../../../data/datasources/quiz/quiz_devine_local_data_source.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/usecases/quiz/start_devine_usecase.dart';
import '../../../service_locator.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/hudhud.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'devine_audio_controller.dart';
import 'quiz_audio_views.dart';
import 'quiz_services.dart';

/// Listening and reading are separate Devine sessions and progress tracks.
class DevinePage extends StatefulWidget {
  static const routeName = '/quiz-devine';

  final QuizServices? services;

  const DevinePage({super.key, this.services});

  @override
  State<DevinePage> createState() => _DevinePageState();
}

class _DevinePageState extends State<DevinePage> {
  late final QuizServices services = widget.services ?? QuizServices.registered;
  late final Future<QuizTexts> textsFuture;
  QuizTexts? texts;
  QuizGameCubit? game;
  DevineAudioController? audio;
  QuizAudioLease? lease;
  StreamSubscription<DevineAudioProgress>? preparationSubscription;
  DevineAudioProgress progress = const DevineAudioProgress(
    downloadedBytes: 0,
    totalBytes: 0,
    ready: false,
  );
  QuizDevineStats? finalStats;
  bool? listening;
  bool preparing = false;
  bool audioReady = false;
  bool wifi = false;
  bool online = true;
  bool loading = false;
  bool recordStarted = false;
  String? error;
  int? playingIndex;

  @override
  void initState() {
    super.initState();
    textsFuture = services.textsRepository.texts();
  }

  Future<void> _start(bool nextListening) async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
      preparing = false;
      audioReady = false;
      playingIndex = null;
      finalStats = null;
      recordStarted = false;
    });
    await preparationSubscription?.cancel();
    await lease?.release();
    lease = null;
    await game?.close();
    try {
      final mode = nextListening ? 'ecoute' : 'lecture';
      final local = await locator.getAsync<QuizDevineLocalDataSource>();
      final stats = await local.currentStats(mode);
      final played = await local.playedExcerptIds(mode);
      final session = await locator<StartDevineUseCase>()(
        listening: nextListening,
        level: stats.level,
        playedExcerptIds: played,
      );
      final cubit = QuizGameCubit(
        session,
        record: services.recordAnswer,
        saveHelp: services.saveHelp,
        clock: services.clock,
      );
      DevineAudioController? controller;
      if (nextListening) {
        controller = await DevineAudioController.registered();
        await controller.queueSeries(session);
        final catalog = await locator<StartDevineUseCase>().devine.catalog();
        final settings = await services.settings.settings();
        final rules = await services.rules.rules();
        unawaited(
          controller.queueRemainingLevel(
            catalog,
            stats.level,
            wifiOnly: settings.wifiOnly(rules.audioWifiOnlyByDefault),
          ),
        );
        wifi = await controller.queue.hasWifi();
        online = await controller.queue.isOnline();
      }
      if (!mounted) {
        await cubit.close();
        return;
      }
      setState(() {
        listening = nextListening;
        game = cubit;
        audio = controller;
        preparing = nextListening;
        loading = false;
      });
      if (nextListening) {
        final checked = Completer<void>();
        preparationSubscription = controller!.preparation(session).listen((p) {
          final first = !checked.isCompleted;
          if (mounted) setState(() => progress = p);
          if (first) checked.complete();
          // The whole series already cached: straight to the question.
          if (first && p.ready && mounted) _beginListening();
        });
        unawaited(() async {
          // Offline, nothing more can arrive: once the cache is checked,
          // reading is offered at once instead of after 10 s.
          if (online) {
            await Future<void>.delayed(const Duration(seconds: 10));
          } else {
            await checked.future;
          }
          if (!mounted || !preparing || progress.ready) return;
          final switchMode = await showContinueReadingOffer(context, texts!);
          if (switchMode && mounted) unawaited(_start(false));
        }());
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          loading = false;
          error = '$e';
        });
      }
    }
  }

  void _beginListening() {
    if (!progress.ready) return;
    setState(() => preparing = false);
    unawaited(_play());
  }

  Future<void> _play({bool retry = false}) async {
    final state = game?.state;
    final item = state?.item;
    final controller = audio;
    if (item == null || controller == null || listening != true) return;
    if (!retry && playingIndex == state!.number && audioReady) {
      await locator<QuizRecitationPlayer>().playFiles(
        (await controller.paths(item))!,
      );
      return;
    }
    setState(() {
      audioReady = false;
      playingIndex = state!.number;
    });
    try {
      final paths = retry
          ? await controller.retry(item)
          : await controller.paths(item);
      if (paths == null) throw StateError('Excerpt unavailable');
      lease ??= await locator<AudioCoordinator>().requestQuizAudio();
      await locator<QuizRecitationPlayer>().playFiles(paths);
      if (mounted) setState(() => audioReady = true);
    } catch (_) {
      if (!mounted) return;
      final choice = await showQuizAudioFailure(context, texts!);
      if (!mounted) return;
      if (choice == QuizAudioFailureChoice.retry) {
        unawaited(_play(retry: true));
      } else if (choice == QuizAudioFailureChoice.read) {
        unawaited(_start(false));
      }
    }
  }

  void _next() {
    final cubit = game;
    if (cubit == null) return;
    cubit.next();
    if (cubit.state.phase == QuizGamePhase.finished) {
      unawaited(_recordSeries(cubit.state.session));
    } else if (listening == true) {
      setState(() => audioReady = false);
      unawaited(_play());
    }
  }

  Future<void> _recordSeries(QuizSession session) async {
    if (recordStarted) return;
    recordStarted = true;
    final answers = session.answers.where((a) => a.attempt == 1).toList();
    final score = answers.where((a) => a.outcome.isCorrect).length;
    var streak = 0;
    var bestStreak = 0;
    for (final answer in answers) {
      streak = answer.outcome.isCorrect ? streak + 1 : 0;
      if (streak > bestStreak) bestStreak = streak;
    }
    final confusions = <QuizDevineConfusion>[];
    for (final answer in answers.where((a) => !a.outcome.isCorrect)) {
      final item = session.items[answer.itemIndex];
      confusions.add(
        QuizDevineConfusion(
          excerptId: item.questionId,
          correctSurah: item.link.surah,
          chosenSurah: int.parse(
            item.choices[answer.chosenIndex].text.split(' · ').first,
          ),
        ),
      );
    }
    try {
      final stats = await (await locator.getAsync<QuizDevineLocalDataSource>())
          .recordSeries(
            mode: session.ref,
            level: session.items.first.context['level'] ?? 'facile',
            score: score,
            streak: bestStreak,
            freshExcerpts: session.items
                .where((item) => item.context['fresh'] == 'true')
                .length,
            promotionScore: (await services.rules.rules()).devinePromotionScore,
            confusions: confusions,
          );
      if (mounted) setState(() => finalStats = stats);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  @override
  void dispose() {
    unawaited(preparationSubscription?.cancel());
    unawaited(lease?.release());
    unawaited(game?.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = texts;
    final c = QuizColors.of(context);
    if (copy == null) {
      return FutureBuilder<QuizTexts>(
        future: textsFuture,
        builder: (context, snapshot) {
          if (snapshot.hasData) {
            texts = snapshot.requireData;
            return _modeChoice(snapshot.requireData);
          }
          return Scaffold(
            backgroundColor: c.background,
            body: Center(
              child: snapshot.hasError
                  ? Text('${snapshot.error}', style: TextStyle(color: c.error))
                  : const CircularProgressIndicator(),
            ),
          );
        },
      );
    }
    if (loading) {
      return Scaffold(
        backgroundColor: c.background,
        body: Center(
          child: error == null
              ? const CircularProgressIndicator()
              : Text(error!, style: TextStyle(color: c.error)),
        ),
      );
    }
    if (listening == null) return _modeChoice(copy);
    final cubit = game;
    if (cubit == null) return _modeChoice(copy);
    if (preparing) {
      return QuizAudioPrepPage(
        texts: copy,
        excerptCount: cubit.state.session.items.length,
        downloadedBytes: progress.downloadedBytes,
        totalBytes: progress.totalBytes,
        isWifi: wifi,
        ready: progress.ready,
        onStart: _beginListening,
        onRead: () => unawaited(_start(false)),
      );
    }
    return BlocProvider.value(
      value: cubit,
      child: BlocBuilder<QuizGameCubit, QuizGameState>(
        builder: (context, state) => state.phase == QuizGamePhase.finished
            ? _end(copy, state)
            : _question(copy, state),
      ),
    );
  }

  Widget _modeChoice(QuizTexts copy) {
    final c = QuizColors.of(context);
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(backgroundColor: c.background),
      // Centred when there is room, scrolls with a large font.
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: (constraints.maxHeight - 48).clamp(
                  0,
                  double.infinity,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: Hudhud(size: 96)),
                  const SizedBox(height: 24),
                  Text(
                    copy.of(QuizTextKeys.devineTitre),
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(
                      size: 26,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    copy.of(QuizTextKeys.devineChoisirMode),
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(
                      size: 15,
                      color: c.inkSecondary,
                    ),
                  ),
                  const SizedBox(height: 28),
                  QuizPrimaryButton(
                    label: copy.of(QuizTextKeys.devineModeEcoute),
                    icon: Icons.headphones_rounded,
                    onPressed: () => unawaited(_start(true)),
                  ),
                  const SizedBox(height: 14),
                  QuizTextButton(
                    label: copy.of(QuizTextKeys.devineModeLecture),
                    onPressed: () => unawaited(_start(false)),
                  ),
                  if (error != null)
                    Text(error!, style: TextStyle(color: c.error)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _question(QuizTexts copy, QuizGameState state) {
    final c = QuizColors.of(context);
    final item = state.item!;
    final isListening = listening == true;
    final result = state.phase == QuizGamePhase.result;
    final surah = quran.getSurahName(item.link.surah);
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        title: Text(copy.of(QuizTextKeys.devineTitre)),
        actions: [
          IconButton(
            tooltip: copy.of(QuizTextKeys.devineQuitter),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          key: ValueKey('devine-question-${state.number}'),
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
          children: [
            Text(
              copy.of(QuizTextKeys.devineCompteur, {
                'n': state.number,
                'total': state.session.items.length,
              }),
              style: QuizTextStyles.poppins(
                size: 14,
                weight: FontWeight.w700,
                color: c.green,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              copy.of(QuizTextKeys.devineNiveau, {
                'niveau': item.context['level'] ?? 'facile',
              }),
              style: QuizTextStyles.poppins(size: 13, color: c.inkSecondary),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: c.border),
              ),
              child: Column(
                children: [
                  if (isListening) ...[
                    StreamBuilder<Duration>(
                      stream: locator<QuizRecitationPlayer>().positionStream,
                      builder: (context, snapshot) {
                        final position = snapshot.data ?? Duration.zero;
                        final duration =
                            locator<QuizRecitationPlayer>().duration ??
                            Duration.zero;
                        final ratio = duration.inMilliseconds == 0
                            ? 0.0
                            : (position.inMilliseconds /
                                      duration.inMilliseconds)
                                  .clamp(0.0, 1.0);
                        String clock(Duration value) =>
                            '${value.inMinutes.toString().padLeft(2, '0')}:'
                            '${(value.inSeconds % 60).toString().padLeft(2, '0')}';
                        return Column(
                          children: [
                            CustomPaint(
                              size: const Size(double.infinity, 68),
                              painter: _DevineWavePainter(
                                progress: ratio,
                                active: c.green,
                                inactive: c.track,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${clock(position)} / ${clock(duration)}',
                              style: QuizTextStyles.poppins(
                                size: 13,
                                color: c.inkMuted,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 12),
                    QuizPrimaryButton(
                      label: copy.of(
                        audioReady
                            ? QuizTextKeys.devineRejouer
                            : QuizTextKeys.devineJouer,
                      ),
                      icon: Icons.play_arrow_rounded,
                      onPressed: () => unawaited(_play()),
                    ),
                    if (!audioReady)
                      Text(
                        copy.of(QuizTextKeys.devineChargement),
                        style: QuizTextStyles.poppins(
                          size: 12,
                          color: c.inkMuted,
                        ),
                      ),
                  ] else ...[
                    for (
                      var ayah = item.link.ayah;
                      ayah <= item.link.ayahEnd;
                      ayah++
                    )
                      Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Text(
                          quran.getVerse(item.link.surah, ayah),
                          textAlign: TextAlign.right,
                          textDirection: TextDirection.rtl,
                          style: TextStyle(
                            fontSize: 25,
                            height: 1.8,
                            color: c.ink,
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 22),
            Text(
              item.question,
              style: QuizTextStyles.poppins(
                size: 19,
                weight: FontWeight.w700,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < item.choices.length; i++) ...[
              _choice(copy, state, i),
              const SizedBox(height: 10),
            ],
            if (state.error != null)
              Text(state.error!, style: TextStyle(color: c.error)),
            if (result) ...[
              const SizedBox(height: 14),
              Text(
                copy.of(
                  state.outcome?.isCorrect == true
                      ? QuizTextKeys.devineBonneReponse
                      : QuizTextKeys.devineMauvaiseReponse,
                  {'sourate': surah},
                ),
                style: QuizTextStyles.poppins(
                  size: 18,
                  weight: FontWeight.w700,
                  color: state.outcome?.isCorrect == true ? c.success : c.error,
                ),
              ),
              if (state.outcome?.isCorrect != true)
                Text(
                  copy.of(QuizTextKeys.devineARevoir),
                  style: QuizTextStyles.poppins(
                    size: 14,
                    color: c.inkSecondary,
                  ),
                ),
              const SizedBox(height: 18),
              QuizPrimaryButton(
                label: copy.of(QuizTextKeys.devineContinuer),
                onPressed: _next,
              ),
            ],
            if (isListening && !result) ...[
              const SizedBox(height: 14),
              QuizTextButton(
                label: copy.of(QuizTextKeys.devineModeLecture),
                onPressed: () async {
                  final choose = await showContinueReadingOffer(context, copy);
                  if (choose && mounted) unawaited(_start(false));
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _choice(QuizTexts copy, QuizGameState state, int index) {
    final c = QuizColors.of(context);
    final item = state.item!;
    final choice = item.choices[index];
    final selected = state.chosenIndex == index;
    final result = state.phase == QuizGamePhase.result;
    final surah = int.parse(choice.text.split(' · ').first);
    final color = result && choice.correct
        ? c.successBackground
        : result && selected
        ? c.errorBackground
        : c.surface;
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        key: ValueKey('devine-choice-$index'),
        borderRadius: BorderRadius.circular(18),
        onTap:
            state.phase == QuizGamePhase.answering &&
                (listening != true || audioReady)
            ? () => unawaited(game!.answer(index))
            : null,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  choice.text,
                  style: QuizTextStyles.poppins(
                    size: 16,
                    weight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // Right-aligned; wraps instead of overflowing with a large
              // font.
              Expanded(
                flex: 2,
                child: Text(
                  quran.getSurahNameArabic(surah),
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.right,
                  style: TextStyle(fontSize: 18, color: c.inkSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _end(QuizTexts copy, QuizGameState state) {
    final c = QuizColors.of(context);
    final session = state.session;
    final score = session.answers.where((a) => a.outcome.isCorrect).length;
    return Scaffold(
      backgroundColor: c.greenDark,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            const Center(child: Hudhud(size: 96)),
            const SizedBox(height: 18),
            Text(
              copy.of(QuizTextKeys.devineFinTitre),
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(
                size: 25,
                weight: FontWeight.w700,
                color: c.surface,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              copy.of(QuizTextKeys.devineFinScore, {
                'score': score,
                'total': session.items.length,
              }),
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 20, color: c.surface),
            ),
            if (finalStats != null) ...[
              const SizedBox(height: 10),
              Text(
                copy.of(QuizTextKeys.devineFinRecord, {
                  'score': finalStats!.bestScore,
                  'total': session.items.length,
                }),
                textAlign: TextAlign.center,
                style: QuizTextStyles.poppins(size: 15, color: c.goldSoft),
              ),
              Text(
                copy.of(QuizTextKeys.devineFinSerie, {
                  'n': finalStats!.bestStreak,
                }),
                textAlign: TextAlign.center,
                style: QuizTextStyles.poppins(size: 15, color: c.goldSoft),
              ),
            ],
            const SizedBox(height: 24),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final outcome in session.firstOutcomes)
                  Icon(
                    outcome?.isCorrect == true
                        ? Icons.check_circle_rounded
                        : Icons.cancel_rounded,
                    color: outcome?.isCorrect == true
                        ? c.successOnDark
                        : c.error,
                    size: 29,
                  ),
              ],
            ),
            const SizedBox(height: 22),
            Text(
              copy.of(QuizTextKeys.devineFinRevoir),
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 15, color: c.onGreenSoft),
            ),
            const SizedBox(height: 28),
            QuizPrimaryButton(
              label: copy.of(QuizTextKeys.devineFinTerminer),
              tone: QuizButtonTone.gold,
              onPressed: () => Navigator.of(context).pop(),
            ),
            if (error != null) Text(error!, style: TextStyle(color: c.error)),
          ],
        ),
      ),
    );
  }
}

class _DevineWavePainter extends CustomPainter {
  const _DevineWavePainter({
    required this.progress,
    required this.active,
    required this.inactive,
  });

  final double progress;
  final Color active;
  final Color inactive;

  @override
  void paint(Canvas canvas, Size size) {
    const count = 36;
    final gap = size.width / count;
    final paint = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < count; i++) {
      final wave =
          (math.sin(i * 1.7).abs() * 0.6 + math.sin(i * 0.43).abs() * 0.4)
              .clamp(0.18, 1.0);
      final height = 10 + wave * (size.height - 14);
      final x = gap * (i + 0.5);
      paint.color = i / count <= progress ? active : inactive;
      paint.strokeWidth = math.min(5, gap * 0.55);
      canvas.drawLine(
        Offset(x, (size.height - height) / 2),
        Offset(x, (size.height + height) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DevineWavePainter oldDelegate) =>
      progress != oldDelegate.progress ||
      active != oldDelegate.active ||
      inactive != oldDelegate.inactive;
}
