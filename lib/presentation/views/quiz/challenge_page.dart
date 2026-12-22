import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_settings.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/challenge_usecases.dart';
import '../../../domain/usecases/quiz/question_pool.dart';
import '../../widgets/quiz/challenge_hearts.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_settings_rows.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'challenge_game_page.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

/// FunDefi: the record, the mode, the questions and the timer.
class ChallengePage extends StatelessWidget {
  static const String routeName = '/quiz-defi';

  const ChallengePage({super.key, this.services});

  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    final challenge = services.challenge!;
    return QuizLoading<(ChallengeOverview, QuizSettings, QuizTexts)>(
      reloadOnReturn: true,
      load: () async {
        await challenge.finish.open();
        return (
          await challenge.load() ?? (throw StateError('No sourates pack')),
          await services.settings.settings(),
          await services.textsRepository.texts(),
        );
      },
      builder: (context, value, reload) => _ChallengeView(
        overview: value.$1,
        settings: value.$2,
        texts: value.$3,
        onTimer: (on) async {
          await services.settings.save(
            (await services.settings.settings()).copyWith(challengeTimer: on),
          );
          reload();
        },
      ),
    );
  }
}

class _ChallengeView extends StatefulWidget {
  const _ChallengeView({
    required this.overview,
    required this.settings,
    required this.texts,
    required this.onTimer,
  });

  final ChallengeOverview overview;
  final QuizSettings settings;
  final QuizTexts texts;
  final ValueChanged<bool> onTimer;

  @override
  State<_ChallengeView> createState() => _ChallengeViewState();
}

class _ChallengeViewState extends State<_ChallengeView> {
  ChallengeMode _mode = ChallengeMode.lives;
  QuestionTheme _theme = QuestionTheme.mixed;

  QuizTexts get _texts => widget.texts;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final rules = widget.overview.rules;
    final timer = widget.settings.timed(rules.challengeTimerByDefault);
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
                  _header(c),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _label(c, QuizTextKeys.defiMode),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _Chip(
                              key: const ValueKey('defi-mode-vies'),
                              label: _texts.of(QuizTextKeys.defiModeVies, {
                                'n': rules.challengeLives,
                              }),
                              selected: _mode == ChallengeMode.lives,
                              onTap: () =>
                                  setState(() => _mode = ChallengeMode.lives),
                            ),
                            _Chip(
                              key: const ValueKey('defi-mode-sans-faute'),
                              label: _texts.of(QuizTextKeys.defiModeSansFaute),
                              selected: _mode == ChallengeMode.flawless,
                              onTap: () => setState(
                                () => _mode = ChallengeMode.flawless,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        _label(c, QuizTextKeys.defiQuestions),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            for (final theme in QuestionTheme.values)
                              _Chip(
                                key: ValueKey('defi-theme-${theme.id}'),
                                label: _texts.of(switch (theme) {
                                  QuestionTheme.mixed =>
                                    QuizTextKeys.defiThemeTout,
                                  QuestionTheme.stories =>
                                    QuizTextKeys.defiThemeRecits,
                                  QuestionTheme.surahs =>
                                    QuizTextKeys.defiThemeSourates,
                                }),
                                selected: _theme == theme,
                                onTap: () => setState(() => _theme = theme),
                              ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Container(
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: QuizSwitchRow(
                            key: const ValueKey('defi-chrono'),
                            title: _texts.of(QuizTextKeys.defiChrono, {
                              's': rules.challengeTimerSeconds,
                            }),
                            subtitle: _texts.of(
                              timer
                                  ? QuizTextKeys.defiChronoOui
                                  : QuizTextKeys.defiChronoNon,
                            ),
                            value: timer,
                            onChanged: widget.onTimer,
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
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: QuizPrimaryButton(
                  key: const ValueKey('defi-start'),
                  icon: Icons.play_arrow_rounded,
                  label: _texts.of(QuizTextKeys.defiLancer),
                  onPressed: () => Navigator.of(context).pushNamed(
                    ChallengeGamePage.routeName,
                    arguments: ChallengeGameArguments(
                      mode: _mode,
                      theme: _theme,
                      timer: timer,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(QuizColors c, QuizTextKey key) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      _texts.of(key),
      style: QuizTextStyles.poppins(
        size: 14,
        weight: FontWeight.w700,
        color: c.ink,
      ),
    ),
  );

  Widget _header(QuizColors c) {
    final flawless = _mode == ChallengeMode.flawless;
    final lives = flawless ? 1 : widget.overview.rules.challengeLives;
    final record = widget.overview.records[_mode] ?? 0;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.greenDark, c.green],
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: c.surface,
                  size: 30,
                ),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
              child: Column(
                children: [
                  ChallengeHearts(
                    left: lives,
                    total: lives,
                    texts: _texts,
                    size: 42,
                  ),
                  const SizedBox(height: 14),
                  Text(
                    _texts.of(QuizTextKeys.jeuxDefiTitre),
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(
                      size: 30,
                      weight: FontWeight.w800,
                      color: c.surface,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    flawless
                        ? _texts.of(QuizTextKeys.defiIntroSansFaute)
                        : _texts.of(QuizTextKeys.defiIntro, {'n': lives}),
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(
                      size: 14.5,
                      height: 1.45,
                      color: c.onGreenSoft,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    key: const ValueKey('defi-record'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: c.surface.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.emoji_events_outlined, color: c.goldSoft),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            switch (record) {
                              0 => _texts.of(QuizTextKeys.defiRecordAucun),
                              1 => _texts.of(QuizTextKeys.defiRecordUn),
                              _ => _texts.of(QuizTextKeys.defiRecord, {
                                'n': record,
                              }),
                            },
                            style: QuizTextStyles.poppins(
                              size: 15,
                              weight: FontWeight.w700,
                              color: c.surface,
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
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Semantics(
      button: true,
      selected: selected,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: selected ? c.greenLight : c.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected ? c.green : c.warmBorder,
              width: 2,
            ),
          ),
          child: Text(
            label,
            style: QuizTextStyles.poppins(
              size: 14,
              weight: FontWeight.w700,
              color: selected ? c.green : c.ink,
            ),
          ),
        ),
      ),
    );
  }
}
