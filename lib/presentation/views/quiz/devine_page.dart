import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:quran/quran.dart' as quran;

import '../../../core/navigation/mushaf_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../core/services/audio_coordinator.dart';
import '../../../core/services/quiz_recitation_player.dart';
import '../../../data/datasources/quiz/quiz_devine_local_data_source.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/session/quiz_session.dart';
import '../../../domain/usecases/quiz/start_devine_usecase.dart';
import '../../../service_locator.dart';
import '../../cubits/quiz/quiz_game_cubit.dart';
import '../../widgets/quiz/quiz_emblem.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../../widgets/quiz/quiz_verse_box.dart';
import '../mushaf_page.dart';
import 'devine_audio_controller.dart';
import 'devine_end_page.dart';
import 'devine_level_name.dart';
import 'quiz_audio_views.dart';
import 'quiz_question_view.dart';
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
  QuizResources? resources;
  QuizGameCubit? game;
  DevineAudioController? audio;
  QuizAudioLease? lease;
  StreamSubscription<DevineAudioProgress>? preparationSubscription;
  DevineAudioProgress progress = const DevineAudioProgress(
    downloadedBytes: 0,
    totalBytes: 0,
    ready: false,
  );
  DevineLevelResult? levelResult;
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
      levelResult = null;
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
      resources = await services.resources();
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

  /// After « Continuer »: the end of the series, or the next excerpt.
  void _onNext(QuizGameState state) {
    if (state.phase == QuizGamePhase.finished) {
      unawaited(_recordSeries(state.session));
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
      final source = await locator.getAsync<QuizDevineLocalDataSource>();
      final level = session.items.first.context['level'] ?? 'facile';
      final before = await source.currentStats(session.ref);
      final promotionScore =
          (await services.rules.rules()).devinePromotionScore;
      final stats = await source.recordSeries(
        mode: session.ref,
        level: level,
        score: score,
        streak: bestStreak,
        freshExcerpts: session.items
            .where((item) => item.context['fresh'] == 'true')
            .length,
        promotionScore: promotionScore,
        confusions: confusions,
      );
      if (!mounted) return;
      setState(
        () => levelResult = DevineLevelResult(
          previousRecord: before.level == level ? before.bestScore : 0,
          playedLevel: level,
          nextLevel: stats.level,
          qualifyingStreak: stats.qualifyingStreak,
          promotionScore: promotionScore,
        ),
      );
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
                  ? Text('${snapshot.error}', style: TextStyle(color: c.danger))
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
              : Text(error!, style: TextStyle(color: c.danger)),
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
      child: BlocConsumer<QuizGameCubit, QuizGameState>(
        listenWhen: (previous, current) =>
            previous.number != current.number ||
            previous.phase != current.phase &&
                current.phase == QuizGamePhase.finished,
        listener: (_, state) => _onNext(state),
        builder: (context, state) => state.phase == QuizGamePhase.finished
            ? _end(copy, state)
            : _question(copy),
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
            padding: QuizLayout.padding(context, const EdgeInsets.all(24)),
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
                  const Center(
                    child: QuizEmblem(icon: Icons.headphones_rounded, size: 96),
                  ),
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
                    Text(error!, style: TextStyle(color: c.danger)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The question screen of the other games: the excerpt to hear or to read
  /// in the card, then the surahs to choose from.
  Widget _question(QuizTexts copy) {
    final isListening = listening == true;
    return QuizQuestionView(
      texts: copy,
      verses: resources!.verses,
      chrome: QuizQuestionChrome(
        helpsEnabled: false,
        vibrations: resources!.vibrations,
        sounds: resources!.sounds,
        answerEnabled: AlwaysStoppedAnimation(!isListening || audioReady),
        cardLabel: (state) {
          final level = copy.of(QuizTextKeys.devineNiveau, {
            'niveau': devineLevelInText(
              copy,
              state.item?.context['level'] ?? 'facile',
            ),
          });
          final count = copy.of(QuizTextKeys.devineCompteur, {
            'n': state.number,
            'total': state.session.items.length,
          });
          return '$level · $count';
        },
        cardArabic: (_) => copy.of(QuizTextKeys.collectionQuestionArabe),
        cardLead: (_, item) => isListening ? _player(copy) : _verse(copy, item),
        choiceSurah: (item, i) =>
            int.tryParse(item.choices[i].text.split(' · ').first),
        resultVerse: (_, item) => _verse(copy, item),
        resultAction: isListening
            ? (copy.of(QuizTextKeys.devineRejouer), () => unawaited(_play()))
            : null,
        footer: (context, _) => isListening
            ? Center(
                child: QuizTextButton(
                  label: copy.of(QuizTextKeys.devineModeLecture),
                  onPressed: () async {
                    final choose = await showContinueReadingOffer(
                      context,
                      copy,
                    );
                    if (choose && mounted) unawaited(_start(false));
                  },
                ),
              )
            : null,
      ),
      onClose: () => Navigator.of(context).pop(),
    );
  }

  Widget _verse(QuizTexts copy, QuizItem item) => QuizVerseBox(
    label: copy.of(QuizTextKeys.memorisationVersetAffiche),
    surah: item.link.surah,
    startAyah: item.link.ayah,
    endAyah: item.link.ayahEnd,
  );

  /// The recitation of the excerpt: its wave, its time and « Rejouer ».
  Widget _player(QuizTexts copy) {
    final c = QuizColors.of(context);
    final player = locator<QuizRecitationPlayer>();
    String clock(Duration value) =>
        '${value.inMinutes.toString().padLeft(2, '0')}:'
        '${(value.inSeconds % 60).toString().padLeft(2, '0')}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StreamBuilder<Duration>(
          stream: player.positionStream,
          builder: (context, snapshot) {
            final position = snapshot.data ?? Duration.zero;
            final duration = player.duration ?? Duration.zero;
            final ratio = duration.inMilliseconds == 0
                ? 0.0
                : (position.inMilliseconds / duration.inMilliseconds).clamp(
                    0.0,
                    1.0,
                  );
            return Column(
              children: [
                CustomPaint(
                  size: const Size(double.infinity, 60),
                  painter: _DevineWavePainter(
                    progress: ratio,
                    active: c.green,
                    inactive: c.track,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${clock(position)} / ${clock(duration)}',
                  style: QuizTextStyles.poppins(size: 13, color: c.inkMuted),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        QuizPrimaryButton(
          label: copy.of(
            audioReady ? QuizTextKeys.devineRejouer : QuizTextKeys.devineJouer,
          ),
          icon: Icons.play_arrow_rounded,
          onPressed: () => unawaited(_play()),
        ),
        if (!audioReady)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              copy.of(QuizTextKeys.devineChargement),
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 12, color: c.inkMuted),
            ),
          ),
        // The relief of the button.
        const SizedBox(height: 6),
      ],
    );
  }

  Widget _end(QuizTexts copy, QuizGameState state) => DevineEndView(
    texts: copy,
    session: state.session,
    listening: listening == true,
    level: levelResult,
    onReplay: (item) => unawaited(_replay(copy, item)),
    onNewSeries: levelResult == null && error == null
        ? null
        : () => unawaited(_start(listening == true)),
    onClose: () => Navigator.of(context).pop(),
    error: error,
  );

  /// A missed excerpt again: heard here, or read on its page.
  Future<void> _replay(QuizTexts copy, QuizItem item) async {
    if (listening != true) {
      await Navigator.of(context).pushNamed(
        MushafPage.routeName,
        arguments: MushafArguments(
          initialPage: quran.getPageNumber(item.link.surah, item.link.ayah),
        ),
      );
      return;
    }
    try {
      final paths = await audio?.paths(item);
      if (paths == null) throw StateError('Excerpt unavailable');
      lease ??= await locator<AudioCoordinator>().requestQuizAudio();
      await locator<QuizRecitationPlayer>().playFiles(paths);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(copy.of(QuizTextKeys.epreuveSonIndisponible))),
        );
    }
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
