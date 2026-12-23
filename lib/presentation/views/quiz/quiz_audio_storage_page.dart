import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_audio_storage.dart';
import '../../../domain/entities/quiz/quiz_features.dart';
import '../../../domain/entities/quiz/quiz_rules.dart';
import '../../../domain/entities/quiz/quiz_settings.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/repositories/quiz/quiz_audio_storage_repository.dart';
import '../../../service_locator.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_settings_rows.dart';
import '../../widgets/quiz/quiz_sheet.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'quiz_juz_sheet.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

/// Finds the recitation files of the quiz, or null when neither Devine nor
/// the memorisation is offered (the « Récitation » group of FunReglages is then hidden).
typedef QuizAudioStorageLoader =
    Future<QuizAudioStorageRepository?> Function(QuizRules rules);

/// The registered storage, once the `audio` pack is installed and a game
/// that uses it is switched on.
Future<QuizAudioStorageRepository?> registeredQuizAudioStorage(
  QuizRules rules,
) async {
  final features = QuizFeatures(rules);
  return features.isAvailable(QuizFeature.guessSurah) ||
          features.isAvailable(QuizFeature.memorisation)
      ? installedQuizAudioStorage()
      : null;
}

/// FunAudioStockage: place used, the Devine lots, the juz of the
/// memorisation, « Seulement en Wi-Fi », « Garder les versets écoutés » and
/// « Vider le cache audio ».
class QuizAudioStoragePage extends StatelessWidget {
  static const String routeName = '/quiz-audio-stockage';

  final QuizServices? services;
  final QuizAudioStorageRepository storage;

  const QuizAudioStoragePage({super.key, this.services, required this.storage});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<
      (QuizAudioStorageState, QuizSettings, QuizTexts, QuizRules)
    >(
      load: () async => (
        await storage.state(),
        await services.settings.settings(),
        await services.textsRepository.texts(),
        await services.rules.rules(),
      ),
      builder: (context, value, reload) => _StorageView(
        services: services,
        storage: storage,
        state: value.$1,
        settings: value.$2,
        texts: value.$3,
        rules: value.$4,
        reload: reload,
      ),
    );
  }
}

class _StorageView extends StatelessWidget {
  final QuizServices services;
  final QuizAudioStorageRepository storage;
  final QuizAudioStorageState state;
  final QuizSettings settings;
  final QuizTexts texts;
  final QuizRules rules;
  final VoidCallback reload;

  const _StorageView({
    required this.services,
    required this.storage,
    required this.state,
    required this.settings,
    required this.texts,
    required this.rules,
    required this.reload,
  });

  Future<void> _setWifiOnly(bool on) async {
    await services.settings.save(settings.copyWith(audioWifiOnly: on));
    await storage.setWifiOnly(on);
    reload();
  }

  Future<void> _setKeep(bool on) async {
    await services.settings.save(settings.copyWith(keepListenedVerses: on));
    if (!on) await storage.removeListenedVerses();
    reload();
  }

  Future<void> _clear(BuildContext context) async {
    final size = quizMegabytes(texts, state.usedBytes);
    final clear = await showQuizSheet<bool>(
      context: context,
      builder: (_) => _ClearSheet(texts: texts, size: size),
    );
    if (clear != true) return;
    await storage.clear();
    reload();
  }

  String _levelName(String level) => switch (level) {
    'facile' => texts.of(QuizTextKeys.audioStockageFacile),
    'moyen' => texts.of(QuizTextKeys.audioStockageMoyen),
    'difficile' => texts.of(QuizTextKeys.audioStockageDifficile),
    _ => level,
  };

  String _lotLine(QuizAudioLot lot) {
    final n = {'n': lot.verseCount};
    if (lot.complete) return texts.of(QuizTextKeys.audioStockageVersets, n);
    if (lot.waitingWifi) {
      return texts.of(QuizTextKeys.audioStockageVersetsAttenteWifi, n);
    }
    if (lot.pending) {
      return texts.of(QuizTextKeys.audioStockageVersetsEnCours, n);
    }
    if (lot.cachedVerses == 0) {
      return texts.of(QuizTextKeys.audioStockageVersetsAVenir, n);
    }
    return texts.of(QuizTextKeys.audioStockageVersets, n);
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final used = quizMegabytes(texts, state.usedBytes);
    final features = QuizFeatures(rules);
    return Scaffold(
      backgroundColor: c.background,
      body: SafeArea(
        child: ListView(
          padding: QuizLayout.padding(
            context,
            const EdgeInsets.fromLTRB(8, 8, 8, 24),
          ),
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: Icon(
                    Icons.chevron_left_rounded,
                    color: c.ink,
                    size: 28,
                  ),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                ),
                Expanded(
                  child: Text(
                    texts.of(QuizTextKeys.reglagesHorsConnexion),
                    style: QuizTextStyles.poppins(
                      size: 20,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: c.surface,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: c.greenLight,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.graphic_eq_rounded, color: c.green),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: QuizSettingsRowText(
                            title: texts.of(
                              QuizTextKeys.reglagesRecitateurDefaut,
                            ),
                            subtitle: texts.of(
                              QuizTextKeys.audioStockagePlace,
                              {'taille': used},
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (state.lots.isNotEmpty &&
                      features.isAvailable(QuizFeature.guessSurah))
                    QuizSettingsGroup(
                      title: texts.of(QuizTextKeys.audioStockageGroupeDevine),
                      rows: [
                        for (final lot in state.lots)
                          QuizActionRow(
                            key: ValueKey('lot-${lot.level}'),
                            title: _levelName(lot.level),
                            subtitle: _lotLine(lot),
                            action: _lotSize(lot, texts),
                            actionColor: lot.complete
                                ? c.green
                                : c.inkSecondary,
                          ),
                      ],
                    ),
                  if (state.juz.isNotEmpty &&
                      features.isAvailable(QuizFeature.memorisation))
                    _JuzGroup(
                      state: state,
                      storage: storage,
                      wifiOnly: settings.wifiOnly(rules.audioWifiOnlyByDefault),
                      texts: texts,
                      reload: reload,
                    ),
                  QuizSettingsGroup(
                    title: texts.of(QuizTextKeys.audioStockageGroupeOptions),
                    rows: [
                      QuizSwitchRow(
                        key: const ValueKey('storage-wifi'),
                        title: texts.of(QuizTextKeys.audioStockageWifi),
                        subtitle: texts.of(QuizTextKeys.audioStockageWifiTexte),
                        value: settings.wifiOnly(rules.audioWifiOnlyByDefault),
                        onChanged: _setWifiOnly,
                      ),
                      QuizSwitchRow(
                        key: const ValueKey('storage-keep'),
                        title: texts.of(QuizTextKeys.audioStockageGarder),
                        subtitle: texts.of(
                          QuizTextKeys.audioStockageGarderTexte,
                        ),
                        value: settings.keepListenedVerses,
                        onChanged: _setKeep,
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Center(
                    child: QuizTextButton(
                      key: const ValueKey('storage-clear'),
                      label: texts.of(QuizTextKeys.audioStockageVider, {
                        'taille': used,
                      }),
                      color: c.onError,
                      onPressed: state.usedBytes > 0
                          ? () => _clear(context)
                          : null,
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

String _lotSize(QuizAudioLot lot, QuizTexts texts) => lot.complete
    ? texts.of(QuizTextKeys.audioStockageTaille, {
        'taille': quizMegabytes(texts, lot.totalBytes),
      })
    : texts.of(QuizTextKeys.audioStockageTaillePartielle, {
        'fait': quizMegabyteNumber(lot.cachedBytes),
        'total': quizMegabytes(texts, lot.totalBytes),
      });

/// « MÉMORISATION · PAR JUZ »: the juz downloaded or under way, then the
/// 30 on demand.
class _JuzGroup extends StatefulWidget {
  const _JuzGroup({
    required this.state,
    required this.storage,
    required this.wifiOnly,
    required this.texts,
    required this.reload,
  });

  final QuizAudioStorageState state;
  final QuizAudioStorageRepository storage;
  final bool wifiOnly;
  final QuizTexts texts;
  final VoidCallback reload;

  @override
  State<_JuzGroup> createState() => _JuzGroupState();
}

class _JuzGroupState extends State<_JuzGroup> {
  bool _all = false;
  Timer? _progress;

  QuizTexts get _texts => widget.texts;

  @override
  void initState() {
    super.initState();
    _follow();
  }

  @override
  void didUpdateWidget(_JuzGroup old) {
    super.didUpdateWidget(old);
    _follow();
  }

  @override
  void dispose() {
    _progress?.cancel();
    super.dispose();
  }

  /// The sizes move on while a juz downloads.
  void _follow() {
    _progress?.cancel();
    final moving = widget.state.juz.any((l) => l.pending && !l.waitingWifi);
    _progress = moving
        ? Timer(const Duration(seconds: 2), widget.reload)
        : null;
  }

  Future<void> _open(QuizAudioLot lot) async {
    final choice = await showQuizJuzSheet(
      context,
      lot: lot,
      storage: widget.state,
      wifiOnly: widget.wifiOnly,
      texts: _texts,
    );
    if (choice != QuizJuzChoice.download) return;
    await widget.storage.downloadJuz(lot.juz!, wifiOnly: widget.wifiOnly);
    widget.reload();
  }

  String _line(QuizAudioLot lot) => _texts.of(
    lot.complete
        ? QuizTextKeys.audioStockageVersets
        : lot.waitingWifi
        ? QuizTextKeys.audioStockageVersetsAttenteWifi
        : lot.pending
        ? QuizTextKeys.audioStockageVersetsEnCours
        : lot.requested
        ? QuizTextKeys.audioStockageJuzPartiel
        : QuizTextKeys.audioStockageVersets,
    {'n': lot.verseCount},
  );

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final juz = widget.state.juz;
    return QuizSettingsGroup(
      title: _texts.of(QuizTextKeys.audioStockageGroupeJuz),
      rows: [
        for (final lot in juz)
          if (_all || lot.complete || lot.pending || lot.requested)
            QuizActionRow(
              key: ValueKey('lot-${lot.level}'),
              title: _texts.of(QuizTextKeys.memorisationZoneJuz, {
                'n': lot.juz!,
              }),
              subtitle: _line(lot),
              action: _lotSize(lot, _texts),
              actionColor: lot.complete ? c.green : c.inkSecondary,
              onTap: lot.complete || lot.pending ? null : () => _open(lot),
            ),
        QuizActionRow(
          key: const ValueKey('juz-all'),
          title: _texts.of(QuizTextKeys.audioStockageJuzTous),
          subtitle: _texts.of(QuizTextKeys.audioStockageJuzTotal, {
            'taille': _texts.of(QuizTextKeys.audioMo, {
              'n': (juz.fold<int>(0, (sum, l) => sum + l.totalBytes) / 1000000)
                  .round(),
            }),
          }),
          action: _texts.of(
            _all
                ? QuizTextKeys.audioStockageJuzReduire
                : QuizTextKeys.audioStockageJuzVoir,
          ),
          actionColor: c.green,
          onTap: () => setState(() => _all = !_all),
        ),
      ],
    );
  }
}

/// Confirmation of « Vider le cache audio ». Pops true to clear.
class _ClearSheet extends StatelessWidget {
  final QuizTexts texts;
  final String size;

  const _ClearSheet({required this.texts, required this.size});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          texts.of(QuizTextKeys.audioViderTitre),
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(
            size: 22,
            weight: FontWeight.w700,
            color: c.ink,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          texts.of(QuizTextKeys.audioViderTexte, {'taille': size}),
          textAlign: TextAlign.center,
          style: QuizTextStyles.poppins(
            size: 14.5,
            height: 1.5,
            color: c.inkSecondary,
          ),
        ),
        const SizedBox(height: 16),
        QuizPrimaryButton(
          label: texts.of(QuizTextKeys.audioViderGarder),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        Center(
          child: QuizTextButton(
            key: const ValueKey('storage-clear-confirm'),
            label: texts.of(QuizTextKeys.audioViderConfirmer),
            color: c.onError,
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ),
      ],
    );
  }
}
