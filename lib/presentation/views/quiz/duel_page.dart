import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_rules.dart';
import '../../../domain/entities/quiz/quiz_settings.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/question_pool.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_choice_chip.dart';
import '../../widgets/quiz/quiz_card.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'duel_game_page.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

/// FunDuel: the first names, the number of questions and the theme.
class DuelPage extends StatelessWidget {
  static const String routeName = '/quiz-duel';

  const DuelPage({super.key, this.services});

  final QuizServices? services;

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(QuizRules, QuizSettings, QuizTexts)>(
      load: () async => (
        await services.rules.rules(),
        await services.settings.settings(),
        await services.textsRepository.texts(),
      ),
      builder: (context, value, _) => _DuelView(
        counts: value.$1.duelQuestionCounts,
        names: value.$2.duelNames,
        texts: value.$3,
        onNames: (names) async => services.settings.save(
          (await services.settings.settings()).copyWith(duelNames: names),
        ),
      ),
    );
  }
}

class _DuelView extends StatefulWidget {
  const _DuelView({
    required this.counts,
    required this.names,
    required this.texts,
    required this.onNames,
  });

  final List<int> counts;
  final (String, String) names;
  final QuizTexts texts;
  final Future<void> Function((String, String) names) onNames;

  @override
  State<_DuelView> createState() => _DuelViewState();
}

class _DuelViewState extends State<_DuelView> {
  static const _longestName = 14;

  late final _one = TextEditingController(text: widget.names.$1);
  late final _two = TextEditingController(text: widget.names.$2);
  late int _count = widget.counts.first;
  QuestionTheme _theme = QuestionTheme.mixed;

  QuizTexts get _texts => widget.texts;

  @override
  void dispose() {
    _one.dispose();
    _two.dispose();
    super.dispose();
  }

  void _start() {
    FocusScope.of(context).unfocus();
    final names = (_one.text.trim(), _two.text.trim());
    widget.onNames(names).ignore();
    Navigator.of(context).pushNamed(
      DuelGamePage.routeName,
      arguments: DuelGameArguments(names: names, count: _count, theme: _theme),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Scaffold(
      backgroundColor: c.background,
      body: AnnotatedRegion<SystemUiOverlayStyle>(
        value: c.statusBar,
        child: SafeArea(
          child: Column(
            children: [
              QuizColumn(
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(Icons.close_rounded, color: c.inkSecondary),
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).closeButtonTooltip,
                    ),
                    Expanded(
                      child: Text(
                        _texts.of(QuizTextKeys.duelTitre),
                        style: QuizTextStyles.poppins(
                          size: 18,
                          weight: FontWeight.w700,
                          color: c.ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: QuizLayout.padding(
                    context,
                    const EdgeInsets.fromLTRB(20, 2, 20, 4),
                  ),
                  children: [
                    // « VS » sits across the two cards, clear of their texts.
                    Stack(
                      alignment: const Alignment(0.9, 0),
                      children: [
                        Column(
                          spacing: 8,
                          children: [
                            _PlayerCard(
                              number: 1,
                              title: _texts.of(QuizTextKeys.duelJoueur1),
                              label: _texts.of(QuizTextKeys.duelPrenom),
                              hint: _texts.of(QuizTextKeys.duelNom1),
                              controller: _one,
                              longest: _longestName,
                            ),
                            _PlayerCard(
                              number: 2,
                              title: _texts.of(QuizTextKeys.duelJoueur2),
                              label: _texts.of(QuizTextKeys.duelPrenom),
                              hint: _texts.of(QuizTextKeys.duelNom2),
                              controller: _two,
                              longest: _longestName,
                            ),
                          ],
                        ),
                        _Versus(text: _texts.of(QuizTextKeys.duelVs)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 18,
                      runSpacing: 12,
                      children: [
                        _choices(c, QuizTextKeys.duelQuestions, [
                          for (final count in widget.counts)
                            QuizChoiceChip(
                              key: ValueKey('duel-count-$count'),
                              label: '$count',
                              selected: _count == count,
                              onTap: () => setState(() => _count = count),
                            ),
                        ], inline: true),
                        _choices(c, QuizTextKeys.duelTheme, [
                          for (final (theme, key) in const [
                            (QuestionTheme.mixed, QuizTextKeys.defiThemeTout),
                            (
                              QuestionTheme.stories,
                              QuizTextKeys.defiThemeRecits,
                            ),
                            (
                              QuestionTheme.surahs,
                              QuizTextKeys.defiThemeSourates,
                            ),
                          ])
                            QuizChoiceChip(
                              key: ValueKey('duel-theme-${theme.id}'),
                              label: _texts.of(key),
                              selected: _theme == theme,
                              onTap: () => setState(() => _theme = theme),
                            ),
                        ]),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: quizCardDecoration(c),
                      child: Row(
                        children: [
                          Icon(Icons.stay_current_portrait, color: c.onGold),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _texts.of(QuizTextKeys.duelConsigne),
                              style: QuizTextStyles.poppins(
                                size: 12.5,
                                height: 1.35,
                                color: c.ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              QuizColumn(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                child: QuizPrimaryButton(
                  key: const ValueKey('duel-start'),
                  icon: Icons.play_arrow_rounded,
                  label: _texts.of(QuizTextKeys.duelLancer),
                  onPressed: _start,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The title above its choices or, for a few short ones, beside them.
  Widget _choices(
    QuizColors c,
    QuizTextKey title,
    List<Widget> chips, {
    bool inline = false,
  }) {
    final label = Text(
      _texts.of(title),
      style: QuizTextStyles.poppins(
        size: 14,
        weight: FontWeight.w700,
        color: c.ink,
      ),
    );
    final choices = Wrap(spacing: 8, runSpacing: 8, children: chips);
    return inline
        ? Wrap(
            spacing: 12,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [label, choices],
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [label, choices],
          );
  }
}

class _Versus extends StatelessWidget {
  const _Versus({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [c.gold, c.goldDeep]),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: c.goldShadow, offset: const Offset(0, 3))],
      ),
      child: Text(
        text,
        textScaler: TextScaler.noScaling,
        style: QuizTextStyles.poppins(
          size: 15,
          weight: FontWeight.w800,
          color: c.goldInk,
        ),
      ),
    );
  }
}

class _PlayerCard extends StatelessWidget {
  const _PlayerCard({
    required this.number,
    required this.title,
    required this.label,
    required this.hint,
    required this.controller,
    required this.longest,
  });

  final int number;
  final String title;
  final String label;
  final String hint;
  final TextEditingController controller;
  final int longest;

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final (background, ink) = c.recitTiles[number - 1];
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          DuelAvatar(text: '$number', color: ink, size: 40),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: QuizTextStyles.poppins(
                    size: 12,
                    weight: FontWeight.w700,
                    letterSpacing: 0.5,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 4),
                Semantics(
                  label: label,
                  child: TextField(
                    key: ValueKey('duel-name-$number'),
                    controller: controller,
                    textCapitalization: TextCapitalization.words,
                    autocorrect: false,
                    textInputAction: number == 1
                        ? TextInputAction.next
                        : TextInputAction.done,
                    inputFormatters: [
                      LengthLimitingTextInputFormatter(longest),
                    ],
                    style: QuizTextStyles.poppins(
                      size: 16,
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                    decoration: InputDecoration(
                      isDense: true,
                      constraints: const BoxConstraints(minHeight: 44),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      hintText: hint,
                      hintStyle: QuizTextStyles.poppins(
                        size: 16,
                        color: c.inkMuted,
                      ),
                      filled: true,
                      fillColor: c.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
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
