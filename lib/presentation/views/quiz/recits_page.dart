import 'package:flutter/material.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/recit_overview_usecase.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'medal_pages.dart';
import 'quiz_counted_texts.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';
import 'recit_page.dart';

/// FunRecits: the 18 stories in the order of the prophets, the story in
/// progress first, and the stars won.
class RecitsPage extends StatelessWidget {
  static const String routeName = '/quiz-recits';

  final QuizServices? services;

  const RecitsPage({super.key, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(RecitsList, QuizTexts)>(
      load: () async => (
        await LoadRecitsListUseCase(services.recits, services.progress)(),
        await services.textsRepository.texts(),
      ),
      builder: (context, value, reload) {
        final (list, texts) = value;
        Future<void> open(String recitId) async {
          await Navigator.of(
            context,
          ).pushNamed(RecitPage.routeName, arguments: RecitArguments(recitId));
          reload();
        }

        return _RecitsView(list: list, texts: texts, onOpen: open);
      },
    );
  }
}

class _RecitsView extends StatelessWidget {
  final RecitsList list;
  final QuizTexts texts;
  final void Function(String recitId) onOpen;

  const _RecitsView({
    required this.list,
    required this.texts,
    required this.onOpen,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final inProgress = list.inProgress;
    final columns = QuizLayout.columns(
      context,
      tile: 200,
      atLeast: 2,
      atMost: 3,
    );
    return Scaffold(
      backgroundColor: c.listBackground,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: QuizColumn(
                maxWidth: QuizLayout.cards,
                padding: const EdgeInsets.fromLTRB(8, 10, 16, 8),
                child: Row(
                  children: [
                    IconButton(
                      onPressed: () => Navigator.of(context).maybePop(),
                      icon: Icon(
                        Icons.chevron_left_rounded,
                        color: c.ink,
                        size: 28,
                      ),
                      tooltip: MaterialLocalizations.of(
                        context,
                      ).backButtonTooltip,
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            texts.of(QuizTextKeys.jeuxRecitsTitre),
                            style: QuizTextStyles.poppins(
                              size: 22,
                              weight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                          Text(
                            texts.of(QuizTextKeys.jeuxRecitsResume, {
                              'n': list.recits.length,
                              'm': list.mancheCount,
                            }),
                            style: QuizTextStyles.poppins(
                              size: 13,
                              color: c.inkSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // The stars open « Mes médailles », the only way back
                    // to the medals in the 1.5.0.
                    GestureDetector(
                      key: const ValueKey('recits-medals'),
                      onTap: () =>
                          Navigator.of(context).pushNamed(MedalsPage.routeName),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: c.surface,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star_rounded,
                              size: 18,
                              color: c.goldDeep,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              texts.of(QuizTextKeys.jeuxEtoilesSur, {
                                'n': list.stars,
                                'total': list.maxStars,
                              }),
                              style: QuizTextStyles.poppins(
                                weight: FontWeight.w700,
                                color: c.onGold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (inProgress != null)
              SliverPadding(
                padding: QuizLayout.padding(
                  context,
                  const EdgeInsets.fromLTRB(20, 8, 20, 6),
                  maxWidth: QuizLayout.cards,
                ),
                sliver: SliverToBoxAdapter(
                  child: _InProgressCard(
                    overview: inProgress,
                    texts: texts,
                    onTap: () => onOpen(inProgress.recit.id),
                  ),
                ),
              ),
            SliverPadding(
              padding: QuizLayout.padding(
                context,
                const EdgeInsets.fromLTRB(20, 12, 20, 12),
                maxWidth: QuizLayout.cards,
              ),
              sliver: SliverToBoxAdapter(
                child: Text(
                  texts.of(QuizTextKeys.jeuxRecitsOrdre),
                  style: QuizTextStyles.poppins(
                    size: 18,
                    weight: FontWeight.w700,
                    color: c.ink,
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: QuizLayout.padding(
                context,
                const EdgeInsets.fromLTRB(20, 0, 20, 24),
                maxWidth: QuizLayout.cards,
              ),
              // Rows of tiles of the same height, each as tall as its
              // text needs (a large system font wraps the lines).
              sliver: SliverList.separated(
                itemCount: (list.recits.length / columns).ceil(),
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, row) {
                  Widget tile(int index) => index < list.recits.length
                      ? _RecitTile(
                          overview: list.recits[index],
                          colors: c.recitTiles[index % c.recitTiles.length],
                          texts: texts,
                          onTap: () => onOpen(list.recits[index].recit.id),
                        )
                      : const SizedBox.shrink();
                  return IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (var i = 0; i < columns; i++) ...[
                          if (i > 0) const SizedBox(width: 12),
                          Expanded(child: tile(row * columns + i)),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InProgressCard extends StatelessWidget {
  final RecitOverview overview;
  final QuizTexts texts;
  final VoidCallback onTap;

  const _InProgressCard({
    required this.overview,
    required this.texts,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final next = overview.next.manche;
    return Semantics(
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [c.greenHeader, c.greenDark],
            ),
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(color: c.greenShadow, offset: const Offset(0, 5)),
            ],
          ),
          child: Row(
            children: [
              Text(
                overview.recit.nameAr,
                textDirection: TextDirection.rtl,
                style: QuizTextStyles.arabic(
                  size: 44,
                  color: c.goldSoft,
                ).copyWith(height: 1.3),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      texts.of(QuizTextKeys.jeuxRecitsEnCours),
                      style: QuizTextStyles.poppins(
                        size: 11.5,
                        weight: FontWeight.w700,
                        letterSpacing: 0.9,
                        color: c.goldSoft,
                      ),
                    ),
                    Text(
                      overview.recit.character,
                      style: QuizTextStyles.poppins(
                        size: 18,
                        weight: FontWeight.w700,
                        color: c.onFill,
                      ),
                    ),
                    Text(
                      texts.of(QuizTextKeys.jeuxRecitsEnCoursManche, {
                        'm': next.number,
                        'titre': next.title,
                      }),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: QuizTextStyles.poppins(
                        size: 13,
                        color: QuizColors.onGreenMuted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: c.goldSoft,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.play_arrow_rounded, color: c.greenDark),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecitTile extends StatelessWidget {
  final RecitOverview overview;
  final (Color, Color) colors;
  final QuizTexts texts;
  final VoidCallback onTap;

  const _RecitTile({
    required this.overview,
    required this.colors,
    required this.texts,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final (background, ink) = colors;
    final recit = overview.recit;
    return Semantics(
      button: true,
      label: recit.character,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 148),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                recit.nameAr,
                textAlign: TextAlign.right,
                textDirection: TextDirection.rtl,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: QuizTextStyles.arabic(
                  size: 34,
                  color: ink,
                ).copyWith(height: 1.3),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recit.character,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: QuizTextStyles.poppins(
                      weight: FontWeight.w700,
                      color: c.ink,
                    ),
                  ),
                  Text(
                    recitSummaryText(
                      texts,
                      overview.manches.length,
                      recit.questionCount,
                    ),
                    style: QuizTextStyles.poppins(size: 12, color: c.inkBody),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final manche in overview.manches)
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: manche.finished ? ink : c.surface,
                            border: Border.all(color: ink, width: 1.5),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
