import 'package:flutter/material.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/progress/knowledge_key.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/collection_usecases.dart';
import '../../../domain/usecases/quiz/numbers_usecases.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import '../../widgets/quiz/surah_number_card.dart';
import 'numbers_game_page.dart';
import 'numbers_texts.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';

/// A few surahs that follow each other, to read with their numbers before
/// the questions.
class NumbersDiscoverPage extends StatefulWidget {
  static const String routeName = '/quiz-numeros';

  const NumbersDiscoverPage({super.key, required this.group, this.services});

  final NumberGroup group;
  final QuizServices? services;

  @override
  State<NumbersDiscoverPage> createState() => _NumbersDiscoverPageState();
}

class _NumbersDiscoverPageState extends State<NumbersDiscoverPage> {
  late final _services = widget.services ?? QuizServices.registered;

  /// The questions are opening.
  bool _leaving = false;

  Future<void> _ready(bool learned) async {
    if (learned) return Navigator.of(context).pop();
    if (_leaving) return;
    _leaving = true;
    await _services.numbers!.repository.discover([
      for (final surah in widget.group.surahs) KnowledgeKey.surahNumber(surah),
    ]);
    if (!mounted) return;
    await Navigator.of(context).pushReplacementNamed(
      NumbersGamePage.routeName,
      arguments: NumbersGameArguments.practice(widget.group),
    );
  }

  @override
  Widget build(BuildContext context) =>
      QuizLoading<(SurahCollection, QuizTexts)>(
        load: () async => (
          (await _services.collection!())!,
          await _services.textsRepository.texts(),
        ),
        builder: (context, value, _) {
          final c = QuizColors.of(context);
          final (collection, texts) = value;
          final surahs = [
            for (final surah in widget.group.surahs) collection.of(surah),
          ];
          final learned = surahs.every((s) => s.number.isLearned);
          return Scaffold(
            backgroundColor: c.background,
            appBar: AppBar(
              backgroundColor: c.background,
              surfaceTintColor: Colors.transparent,
              foregroundColor: c.ink,
              title: Text(
                numberGroupText(texts, widget.group),
                style: QuizTextStyles.poppins(
                  size: 18,
                  weight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
            ),
            body: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: QuizLayout.padding(
                      context,
                      const EdgeInsets.fromLTRB(20, 4, 20, 12),
                      safeSides: true,
                    ),
                    children: [
                      Text(
                        texts.of(QuizTextKeys.numerosDecouvrirTexte),
                        style: QuizTextStyles.poppins(
                          size: 14.5,
                          color: c.inkBody,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 4),
                      for (final surah in surahs)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: SurahNumberCard(
                            key: ValueKey('number-${surah.surah}'),
                            surah: surah.surah,
                            name: surah.name,
                            meaning: surah.meaning,
                          ),
                        ),
                    ],
                  ),
                ),
                SafeArea(
                  top: false,
                  child: QuizColumn(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      child: QuizPrimaryButton(
                        key: const ValueKey('numbers-ready'),
                        label: texts.of(
                          learned
                              ? QuizTextKeys.maitriseRelu
                              : QuizTextKeys.maitrisePret,
                        ),
                        tone: learned
                            ? QuizButtonTone.green
                            : QuizButtonTone.gold,
                        onPressed: () => _ready(learned),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      );
}
