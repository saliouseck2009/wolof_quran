import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/quiz_config.dart';
import '../../../domain/entities/quiz/installed_quiz_content.dart';
import '../../../domain/entities/quiz/quiz_bootstrap_texts.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/repositories/quiz/quiz_content_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../service_locator.dart';
import '../../widgets/quiz/quiz_emblem.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'quiz_home_page.dart';

/// The door of the quiz. With content installed it opens [destination]
/// at once and checks for an update in the background. Without content it
/// downloads it (FunContenuPrep), or explains why it cannot: no network
/// (FunContenuHorsLigne) or an app too old for the content.
///
/// These screens show before the `textes` pack exists, so their texts are
/// [quizBootstrapTexts].
class QuizEntryPage extends StatefulWidget {
  static const String routeName = '/quiz';

  /// Where the quiz starts once its content is there.
  static const String defaultDestination = QuizHomePage.routeName;

  final String destination;

  /// Opened over [destination] once the content is ready.
  final String? openAfter;
  final QuizContentRepository? repository;

  const QuizEntryPage({
    super.key,
    this.destination = defaultDestination,
    this.openAfter,
    this.repository,
  });

  @override
  State<QuizEntryPage> createState() => _QuizEntryPageState();
}

enum _Step { checking, preparing, ready, offline, appTooOld }

class _QuizEntryPageState extends State<QuizEntryPage> {
  late final QuizContentRepository _repository =
      widget.repository ?? locator<QuizContentRepository>();

  _Step _step = _Step.checking;
  int _doneBytes = 0;
  int? _totalBytes;
  String? _minVersion;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  Future<void> _open() async {
    final InstalledQuizContent? installed = await _repository.installed();
    if (!mounted) return;
    if (installed != null) {
      // Daily check in the background: the quiz opens without waiting.
      unawaited(_repository.update());
      _start();
      return;
    }
    await _prepare();
  }

  Future<void> _prepare() async {
    setState(() {
      _step = _Step.preparing;
      _doneBytes = 0;
      _totalBytes = null;
    });
    final update = await _repository.update(
      onProgress: (done, total) {
        if (!mounted) return;
        setState(() {
          _doneBytes = done;
          _totalBytes = total;
        });
      },
    );
    if (!mounted) return;
    setState(() {
      if (update.content != null) {
        _step = _Step.ready;
      } else if (update.appUpdateRequired != null) {
        _step = _Step.appTooOld;
        _minVersion = update.appUpdateRequired;
      } else {
        _step = _Step.offline;
      }
    });
  }

  void _start() {
    final navigator = Navigator.of(context);
    unawaited(navigator.pushReplacementNamed(widget.destination));
    final openAfter = widget.openAfter;
    if (openAfter != null) unawaited(navigator.pushNamed(openAfter));
  }

  void _back() => Navigator.of(context).maybePop();

  Future<void> _openStore() async {
    final url = Platform.isIOS ? quizStoreUrlIos : quizStoreUrlAndroid;
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    // No rules yet to say the language of the quiz: the one of the app.
    final texts = quizBootstrapTexts(
      AppLocalizations.of(context)?.localeName ?? 'fr',
    );
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(title: texts.of(QuizTextKeys.contenuTitre), onBack: _back),
            Expanded(
              child: switch (_step) {
                _Step.checking => const SizedBox.shrink(),
                _Step.preparing || _Step.ready => _Preparing(
                  texts: texts,
                  doneBytes: _doneBytes,
                  totalBytes: _totalBytes,
                  ready: _step == _Step.ready,
                ),
                _Step.offline => _Missing(
                  icon: Icons.cloud_off_rounded,
                  title: texts.of(QuizTextKeys.contenuHorsLigneTitre),
                  text: texts.of(QuizTextKeys.contenuHorsLigneTexte),
                  notice: texts.of(QuizTextKeys.contenuHorsLigneBadge),
                  noticeIcon: Icons.wifi_off_rounded,
                ),
                _Step.appTooOld => _Missing(
                  icon: Icons.system_update_rounded,
                  title: texts.of(QuizTextKeys.contenuMajTitre),
                  text: texts.of(QuizTextKeys.contenuMajTexte, {
                    'version': _minVersion ?? '',
                  }),
                ),
              },
            ),
            QuizColumn(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 26),
              child: switch (_step) {
                _Step.checking => const SizedBox.shrink(),
                _Step.preparing => _WaitingButton(
                  label: texts.of(QuizTextKeys.contenuPrepBoutonAttente),
                ),
                _Step.ready => QuizPrimaryButton(
                  label: texts.of(QuizTextKeys.contenuPrepBouton),
                  onPressed: _start,
                ),
                _Step.offline => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    QuizPrimaryButton(
                      label: texts.of(QuizTextKeys.contenuReessayer),
                      icon: Icons.refresh_rounded,
                      onPressed: _prepare,
                    ),
                    const SizedBox(height: 10),
                    QuizTextButton(
                      label: texts.of(QuizTextKeys.contenuRetourLecture),
                      color: c.green,
                      onPressed: _back,
                    ),
                  ],
                ),
                _Step.appTooOld => Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    QuizPrimaryButton(
                      label: texts.of(QuizTextKeys.contenuMajBouton),
                      onPressed: _openStore,
                    ),
                    const SizedBox(height: 10),
                    QuizTextButton(
                      label: texts.of(QuizTextKeys.contenuRetourLecture),
                      color: c.green,
                      onPressed: _back,
                    ),
                  ],
                ),
              },
            ),
          ],
        ),
      ),
    );
  }
}

/// Megabytes as the mockup writes them: one decimal, « 1,8 » or "1.8". A size
/// to download shows at least « 0,1 » ([atLeastATenth]); bytes already
/// downloaded are rounded down, so the count never runs ahead of the bar.
String formatQuizMegabytes(
  int bytes, {
  bool atLeastATenth = true,
  String language = 'fr',
}) {
  if (bytes <= 0) return '0';
  final tenths = atLeastATenth
      ? (bytes / 100000).round().clamp(1, 1 << 30)
      : bytes ~/ 100000;
  final whole = tenths ~/ 10;
  final decimal = tenths % 10;
  if (decimal == 0) return '$whole';
  return language == 'fr' ? '$whole,$decimal' : '$whole.$decimal';
}

class _Header extends StatelessWidget {
  final String title;
  final VoidCallback onBack;

  const _Header({required this.title, required this.onBack});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return QuizColumn(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Row(
        children: [
          IconButton(
            onPressed: onBack,
            icon: Icon(Icons.chevron_left_rounded, color: c.ink, size: 28),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          ),
          const SizedBox(width: 2),
          Text(
            title,
            style: QuizTextStyles.poppins(
              size: 20,
              weight: FontWeight.w700,
              color: c.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _Preparing extends StatelessWidget {
  final QuizTexts texts;
  final int doneBytes;
  final int? totalBytes;
  final bool ready;

  const _Preparing({
    required this.texts,
    required this.doneBytes,
    required this.totalBytes,
    required this.ready,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final total = totalBytes;
    final double? progress = ready
        ? 1
        : total == null || total == 0
        ? null
        : doneBytes / total;
    return Center(
      child: SingleChildScrollView(
        padding: QuizLayout.padding(
          context,
          const EdgeInsets.symmetric(horizontal: 24),
        ),
        child: Column(
          children: [
            const QuizEmblem(icon: Icons.cloud_download_rounded, size: 150),
            const SizedBox(height: 18),
            Text(
              texts.of(QuizTextKeys.contenuPrepTitre),
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(
                size: 22,
                weight: FontWeight.w800,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              texts.of(QuizTextKeys.contenuPrepSousTitre),
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 14, color: c.inkSecondary),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: c.surface,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          texts.of(QuizTextKeys.contenuPrepPaquet),
                          style: QuizTextStyles.poppins(
                            size: 13.5,
                            weight: FontWeight.w700,
                            color: c.ink,
                          ),
                        ),
                      ),
                      if (total != null)
                        Text(
                          texts.of(QuizTextKeys.contenuPrepTaille, {
                            'fait': ready
                                ? formatQuizMegabytes(
                                    total,
                                    language: texts.language,
                                  )
                                : formatQuizMegabytes(
                                    doneBytes,
                                    atLeastATenth: false,
                                    language: texts.language,
                                  ),
                            'total': formatQuizMegabytes(
                              total,
                              language: texts.language,
                            ),
                          }),
                          style: QuizTextStyles.poppins(
                            size: 13.5,
                            color: c.inkSecondary,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 12,
                      backgroundColor: c.track,
                      valueColor: AlwaysStoppedAnimation(c.green),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            _Line(
              icon: Icons.cloud_outlined,
              text: texts.of(QuizTextKeys.contenuPrepHorsLigne),
            ),
            const SizedBox(height: 10),
            _Line(
              icon: Icons.sync_rounded,
              text: texts.of(QuizTextKeys.contenuPrepMisesAJour),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  final IconData icon;
  final String text;

  const _Line({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 18, color: c.green),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            text,
            style: QuizTextStyles.poppins(
              size: 13.5,
              height: 1.4,
              color: c.inkBody,
            ),
          ),
        ),
      ],
    );
  }
}

class _Missing extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final String? notice;
  final IconData? noticeIcon;

  const _Missing({
    required this.icon,
    required this.title,
    required this.text,
    this.notice,
    this.noticeIcon,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: QuizLayout.padding(
          context,
          const EdgeInsets.symmetric(horizontal: 28),
        ),
        child: Column(
          children: [
            QuizEmblem(
              icon: icon,
              size: 150,
              background: c.haloMuted,
              foreground: c.inkMuted,
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(
                size: 22,
                weight: FontWeight.w800,
                color: c.ink,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              text,
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(
                size: 15,
                height: 1.5,
                color: c.inkBody,
              ),
            ),
            if (notice != null) ...[
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: c.halo,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (noticeIcon != null) ...[
                      Icon(noticeIcon, size: 16, color: c.onGold),
                      const SizedBox(width: 8),
                    ],
                    Flexible(
                      child: Text(
                        notice!,
                        style: QuizTextStyles.poppins(
                          size: 13,
                          color: c.onNotice,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The disabled main button of FunContenuPrep (« Commencer · bientôt
/// prêt »), flat and grey-green as in the mockup.
class _WaitingButton extends StatelessWidget {
  final String label;

  const _WaitingButton({required this.label});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Semantics(
      button: true,
      enabled: false,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        decoration: BoxDecoration(
          color: c.buttonWaiting,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(
            size: 17,
            weight: FontWeight.w700,
            color: c.onFill,
          ),
        ),
      ),
    );
  }
}
