import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/surah_sound.dart';
import '../../../domain/repositories/quiz/surah_sound_repository.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_loader.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

/// Opens a page of the path by ear once the audio of its surah is on the
/// phone; before, offers to download it.
class SurahSoundGate extends StatelessWidget {
  const SurahSoundGate({
    super.key,
    required this.surah,
    required this.services,
    required this.builder,
  });

  final int surah;
  final QuizServices services;

  /// The page, with the files of each verse by number.
  final Widget Function(BuildContext context, Map<int, VerseSound> sounds)
  builder;

  @override
  Widget build(BuildContext context) {
    final mastery = services.mastery!;
    return QuizLoading<(QuizTexts, String)>(
      load: () async => (
        await services.textsRepository.texts(),
        await mastery.load.nameOf(surah),
      ),
      builder: (context, loaded, _) => _Gate(
        surah: surah,
        name: loaded.$2,
        texts: loaded.$1,
        repository: mastery.sounds,
        builder: builder,
      ),
    );
  }
}

class _Gate extends StatefulWidget {
  const _Gate({
    required this.surah,
    required this.name,
    required this.texts,
    required this.repository,
    required this.builder,
  });

  final int surah;
  final String name;
  final QuizTexts texts;
  final SurahSoundRepository repository;
  final Widget Function(BuildContext context, Map<int, VerseSound> sounds)
  builder;

  @override
  State<_Gate> createState() => _GateState();
}

class _GateState extends State<_Gate> {
  late StreamSubscription<SurahSound> _watch;
  SurahSound? _sound;

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    _watch = widget.repository.watch(widget.surah).listen((sound) {
      // The page is open: what the download queue does next is not for it.
      if (sound is SurahSoundReady) unawaited(_watch.cancel());
      setState(() => _sound = sound);
    });
  }

  @override
  void dispose() {
    unawaited(_watch.cancel());
    super.dispose();
  }

  Future<void> _download() async {
    setState(() => _sound = const SurahSoundLoading(0));
    await widget.repository.download(widget.surah);
  }

  /// The files are there: only what is made from them is missing.
  Future<void> _prepareAgain() async {
    setState(() => _sound = null);
    await _watch.cancel();
    if (mounted) _listen();
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final texts = widget.texts;
    final sound = _sound;
    if (sound is SurahSoundReady) return widget.builder(context, sound.verses);
    final size = {
      'taille': NumberFormat(
        '0.#',
        texts.language,
      ).format(widget.repository.megabytes(widget.surah)),
    };
    final retry = texts.of(QuizTextKeys.audioErreurReessayer);
    return Scaffold(
      backgroundColor: c.background,
      appBar: AppBar(
        backgroundColor: c.background,
        surfaceTintColor: Colors.transparent,
        foregroundColor: c.ink,
        // Nothing to read while the files are looked at: most of the time the
        // page opens right after, and a name would only flash.
        title: sound == null
            ? null
            : Text(
                widget.name,
                style: QuizTextStyles.poppins(
                  size: 18,
                  weight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
      ),
      body: switch (sound) {
        null || SurahSoundReady() => const Center(child: QuizLoader()),
        SurahSoundMissing(:final outdated) => _Notice(
          icon: Icons.headphones_rounded,
          title: texts.of(
            outdated
                ? QuizTextKeys.oreilleAudioAncienTitre
                : QuizTextKeys.oreilleAudioTitre,
          ),
          text: texts.of(
            outdated
                ? QuizTextKeys.oreilleAudioAncienTexte
                : QuizTextKeys.oreilleAudioTexte,
            size,
          ),
          action: (
            texts.of(QuizTextKeys.oreilleAudioBouton),
            Icons.download_rounded,
            _download,
          ),
        ),
        SurahSoundLoading(:final progress) => _Notice(
          icon: Icons.download_rounded,
          title: texts.of(QuizTextKeys.oreilleAudioAttente, {
            'n': (progress * 100).floor(),
          }),
          text: texts.of(QuizTextKeys.oreilleAudioAttenteTexte),
          progress: progress,
        ),
        SurahSoundFailed() => _Notice(
          icon: Icons.wifi_off_rounded,
          title: texts.of(QuizTextKeys.oreilleAudioEchecTitre),
          text: texts.of(QuizTextKeys.oreilleAudioEchecTexte),
          action: (retry, Icons.refresh_rounded, _download),
        ),
        SurahSoundUnprepared() => _Notice(
          icon: Icons.sd_card_alert_outlined,
          title: texts.of(QuizTextKeys.oreilleAudioPlaceTitre),
          text: texts.of(QuizTextKeys.oreilleAudioPlaceTexte),
          action: (retry, Icons.refresh_rounded, _prepareAgain),
        ),
      },
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.icon,
    required this.title,
    required this.text,
    this.progress,
    this.action,
  });

  final IconData icon;
  final String title;
  final String text;

  /// Of the download, from 0 to 1.
  final double? progress;
  final (String label, IconData icon, VoidCallback onPressed)? action;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: QuizLayout.padding(
                context,
                const EdgeInsets.all(28),
                safeSides: true,
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 44,
                    backgroundColor: c.greenLight,
                    child: Icon(icon, size: 42, color: c.green),
                  ),
                  const SizedBox(height: 22),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(
                      size: 20,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  if (progress != null) ...[
                    const SizedBox(height: 16),
                    // The title says the same thing.
                    ExcludeSemantics(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(5),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 10,
                          color: c.gold,
                          backgroundColor: c.track,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    text,
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(
                      size: 15,
                      height: 1.5,
                      color: c.inkBody,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (action case (final label, final icon, final onPressed))
          SafeArea(
            top: false,
            child: QuizColumn(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
              child: SizedBox(
                width: double.infinity,
                child: QuizPrimaryButton(
                  key: const ValueKey('sound-action'),
                  label: label,
                  icon: icon,
                  onPressed: onPressed,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
