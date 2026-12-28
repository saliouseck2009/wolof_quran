import 'package:flutter/material.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_settings.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/challenge_usecases.dart';
import '../../../domain/usecases/quiz/question_pool.dart';
import '../../widgets/quiz/quiz_status_bar.dart';
import '../../widgets/quiz/challenge_hearts.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_layout.dart';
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
    final roomy = MediaQuery.sizeOf(context).height >= 780;
    return Scaffold(
      backgroundColor: c.background,
      body: QuizStatusBar(
        color: c.greenDark,
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  _header(c, roomy),
                  QuizColumn(
                    padding: EdgeInsets.fromLTRB(20, roomy ? 20 : 12, 20, 4),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _label(c, QuizTextKeys.defiMode),
                        _ChoiceRow(
                          children: [
                            for (final (mode, id, lives, label) in [
                              (
                                ChallengeMode.lives,
                                'vies',
                                rules.challengeLives,
                                _texts.of(QuizTextKeys.defiModeVies, {
                                  'n': rules.challengeLives,
                                }),
                              ),
                              (
                                ChallengeMode.flawless,
                                'sans-faute',
                                1,
                                _texts.of(QuizTextKeys.defiModeSansFaute),
                              ),
                            ])
                              _ChoiceTile(
                                key: ValueKey('defi-mode-$id'),
                                leading: ExcludeSemantics(
                                  child: ChallengeHearts(
                                    left: lives,
                                    total: lives,
                                    texts: _texts,
                                    size: 24,
                                  ),
                                ),
                                label: label,
                                selected: _mode == mode,
                                onTap: () => setState(() => _mode = mode),
                              ),
                          ],
                        ),
                        SizedBox(height: roomy ? 20 : 12),
                        _label(c, QuizTextKeys.defiQuestions),
                        _ChoiceRow(
                          flexes: const [5, 4, 4],
                          children: [
                            for (final (theme, icon, key) in const [
                              (
                                QuestionTheme.mixed,
                                Icons.shuffle_rounded,
                                QuizTextKeys.defiThemeTout,
                              ),
                              (
                                QuestionTheme.stories,
                                Icons.auto_stories_rounded,
                                QuizTextKeys.defiThemeRecits,
                              ),
                              (
                                QuestionTheme.surahs,
                                Icons.grid_view_rounded,
                                QuizTextKeys.defiThemeSourates,
                              ),
                            ])
                              _ChoiceTile(
                                key: ValueKey('defi-theme-${theme.id}'),
                                leading: Icon(icon, size: 24, color: c.green),
                                label: _texts.of(key),
                                selected: _theme == theme,
                                onTap: () => setState(() => _theme = theme),
                              ),
                          ],
                        ),
                        SizedBox(height: roomy ? 20 : 12),
                        _TimerCard(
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
                      ],
                    ),
                  ),
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: QuizColumn(
                padding: EdgeInsets.fromLTRB(20, 8, 20, roomy ? 20 : 12),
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
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      _texts.of(key),
      style: QuizTextStyles.poppins(
        size: 14,
        weight: FontWeight.w700,
        color: c.ink,
      ),
    ),
  );

  Widget _header(QuizColors c, bool roomy) {
    final flawless = _mode == ChallengeMode.flawless;
    final lives = flawless ? 1 : widget.overview.rules.challengeLives;
    final record = widget.overview.records[_mode] ?? 0;
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.greenDark, c.greenHeader],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            QuizColumn(
              padding: EdgeInsets.fromLTRB(
                24,
                roomy ? 18 : 6,
                24,
                roomy ? 26 : 18,
              ),
              child: Column(
                children: [
                  // The same height for one heart: nothing moves with the mode.
                  SizedBox(
                    height: roomy ? 74 : 62,
                    child: Center(
                      child: ChallengeHearts(
                        left: lives,
                        total: lives,
                        texts: _texts,
                        size: roomy ? 46 : 38,
                        raised: true,
                      ),
                    ),
                  ),
                  SizedBox(height: roomy ? 8 : 2),
                  Text(
                    _texts.of(QuizTextKeys.jeuxDefiTitre),
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(
                      size: roomy ? 30 : 26,
                      weight: FontWeight.w800,
                      height: 1.25,
                      color: c.onFill,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    flawless
                        ? _texts.of(QuizTextKeys.defiIntroSansFaute)
                        : _texts.of(QuizTextKeys.defiIntro, {'n': lives}),
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(
                      size: roomy ? 14.5 : 13.5,
                      height: 1.4,
                      color: c.onGreenSoft,
                    ),
                  ),
                  SizedBox(height: roomy ? 18 : 12),
                  Container(
                    key: const ValueKey('defi-record'),
                    padding: EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: roomy ? 9 : 6,
                    ),
                    decoration: BoxDecoration(
                      color: c.gold,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: c.goldShadow,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.emoji_events_rounded,
                          size: 22,
                          color: c.goldInk,
                        ),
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
                              color: c.goldInk,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              child: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: Icon(
                  Icons.chevron_left_rounded,
                  color: c.onFill,
                  size: 30,
                ),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Choices of the same width that fill the line, or one per line with a
/// large font.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({required this.children, this.flexes});

  final List<Widget> children;

  /// Shares of the line, when the labels differ in length.
  final List<int>? flexes;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.textScalerOf(context).scale(10) >= 13) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: children,
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          for (final (i, child) in children.indexed)
            Expanded(flex: flexes?[i] ?? 1, child: child),
        ],
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  const _ChoiceTile({
    super.key,
    required this.leading,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Widget leading;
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
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
          decoration: quizChoiceDecoration(c, selected: selected, radius: 18),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              leading,
              const SizedBox(height: 6),
              Text(
                label,
                textAlign: TextAlign.center,
                style: QuizTextStyles.poppins(
                  size: 13,
                  weight: FontWeight.w700,
                  height: 1.25,
                  color: selected ? c.green : c.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The timer: its icon, what it does and its switch.
class _TimerCard extends StatelessWidget {
  const _TimerCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final radius = BorderRadius.circular(18);
    return MergeSemantics(
      child: Material(
        color: c.surface,
        borderRadius: radius,
        child: InkWell(
          borderRadius: radius,
          onTap: () => onChanged(!value),
          excludeFromSemantics: true,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: c.halo,
                  child: Icon(Icons.timer_outlined, size: 20, color: c.onGold),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: QuizTextStyles.poppins(
                          size: 14,
                          weight: FontWeight.w700,
                          height: 1.3,
                          color: c.ink,
                        ),
                      ),
                      Text(
                        subtitle,
                        style: QuizTextStyles.poppins(
                          size: 12,
                          height: 1.3,
                          color: c.inkSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Switch(
                  value: value,
                  onChanged: onChanged,
                  activeThumbColor: c.onFill,
                  activeTrackColor: c.greenFill,
                  inactiveThumbColor: c.inkMuted,
                  inactiveTrackColor: c.track,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
