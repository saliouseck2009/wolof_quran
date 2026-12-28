import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:quran/quran.dart' as quran;
import 'package:share_plus/share_plus.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/navigation/quiz_page_route.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../core/quiz/quiz_sounds.dart';
import '../../../domain/entities/quiz/mastery.dart' show MasteryWay;
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/entities/quiz/quiz_features.dart';
import '../../../domain/entities/quiz/surah_facts_catalog.dart';
import '../../../domain/usecases/quiz/collection_usecases.dart';
import '../../../domain/usecases/quiz/medal_usecases.dart';
import '../../widgets/backup/backup_reminder_button.dart';
import '../../widgets/quiz/medal_coin.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_layout.dart';
import '../../widgets/quiz/quiz_stage.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'collection_page.dart';
import 'mastery_page.dart';
import 'quiz_day_format.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';
import 'recit_page.dart';

/// « 11 novembre ».
String medalDate(DateTime at, QuizTexts texts) =>
    quizDate(at.toLocal(), texts.language);

/// What the medal screens show, for a story or for a surah.
class MedalView {
  /// The story, `sourate-67`, or [MedalArguments.prayerId].
  final String id;
  final String arabic;

  /// Surah number, on the pill of the coin.
  final int? surah;

  final String title;
  final String text;

  /// How it was learned.
  final String? detail;
  final DateTime? earnedAt;

  /// Three numbers and what they count.
  final List<(String, String)> figures;

  final String shareText;

  /// Under the name on the shared image.
  final String imageLine;
  final String imageDiscover;

  const MedalView({
    required this.id,
    required this.arabic,
    required this.title,
    required this.text,
    required this.earnedAt,
    required this.figures,
    required this.shareText,
    required this.imageLine,
    required this.imageDiscover,
    this.surah,
    this.detail,
  });
}

class _MedalData {
  final MedalView medal;
  final int earnedCount;
  final int total;
  final QuizTexts texts;

  const _MedalData(this.medal, this.earnedCount, this.total, this.texts);
}

Future<_MedalData> _loadMedal(QuizServices services, String id) async {
  final texts = await services.textsRepository.texts();
  if (id == MedalArguments.prayerId) {
    final goal = (await services.mastery!.prayer())!;
    return _MedalData(
      MedalView(
        id: id,
        arabic: 'الصلاة',
        title: texts.of(QuizTextKeys.maPriereMedailleNom),
        text: texts.of(QuizTextKeys.maPriereTuileFini),
        earnedAt: goal.completedAt,
        figures: const [],
        shareText: texts.of(QuizTextKeys.maPriereMessagePartage),
        imageLine: texts.of(QuizTextKeys.maPriereSousTitre),
        imageDiscover: texts.of(QuizTextKeys.partageImageDecouvreSourates),
      ),
      goal.earned,
      goal.total,
      texts,
    );
  }
  if (id.startsWith('sourate-')) {
    final surah = int.parse(id.substring('sourate-'.length));
    final mastery = services.mastery!;
    final ways = await mastery.load.ways(surah);
    final path = ways.values.first;
    final complete = {
      for (final way in ways.values)
        if (way.isComplete) way.way,
    };
    final count = (await mastery.repository.medals()).length;
    return _MedalData(
      MedalView(
        id: id,
        arabic: quran.getSurahNameArabic(surah),
        surah: surah,
        title: path.name,
        text: texts.of(QuizTextKeys.bilansMedailleSourateTexte),
        detail: ways.length == 1 || complete.isEmpty
            ? null
            : texts.of(
                complete.length > 1
                    ? QuizTextKeys.oreilleMedailleDeux
                    : complete.single == MasteryWay.listening
                    ? QuizTextKeys.oreilleMedailleEcouter
                    : QuizTextKeys.oreilleMedailleLire,
              ),
        earnedAt: path.medalAt,
        figures: [
          ('${path.total}', texts.of(QuizTextKeys.maitriseMedailleVersets)),
          (
            '${path.steps.length}',
            texts.of(
              path.steps.length == 1
                  ? QuizTextKeys.maitriseMedailleEtapesUne
                  : QuizTextKeys.maitriseMedailleEtapes,
            ),
          ),
          (
            '${path.daysToMedal ?? 0}',
            texts.of(QuizTextKeys.maitriseMedailleJours),
          ),
        ],
        shareText: texts.of(QuizTextKeys.partageMessageSourate, {
          'sourate': path.name,
        }),
        imageLine: count == 1
            ? texts.of(QuizTextKeys.partageImageProgressionSouratesUne)
            : texts.of(QuizTextKeys.partageImageProgressionSourates, {
                'n': count,
              }),
        imageDiscover: texts.of(QuizTextKeys.partageImageDecouvreSourates),
      ),
      count,
      SurahFactsCatalog.surahCount,
      texts,
    );
  }
  final all = await services.medals();
  final medal = all.firstWhere((m) => m.recit.id == id);
  final recit = medal.recit;
  final earned = all.where((m) => m.earned).length;
  return _MedalData(
    MedalView(
      id: id,
      arabic: recit.nameAr,
      title: recit.character,
      text: texts.of(QuizTextKeys.bilansMedailleTexte, {
        'prophete': recit.character,
      }),
      earnedAt: medal.earnedAt,
      figures: [
        (
          '${medal.stars} / ${recit.maxStars}',
          texts.of(QuizTextKeys.bilansMedailleEtoiles),
        ),
        (
          '${medal.foundAlone} / ${recit.questionCount}',
          texts.of(QuizTextKeys.bilansMedailleTrouveesSeul),
        ),
        (
          recit.surahs.join(' · '),
          texts.of(QuizTextKeys.bilansMedailleSourates),
        ),
      ],
      shareText: texts.of(QuizTextKeys.partageMessageRecit, {
        'prophete': recit.character,
      }),
      imageLine: earned == 1
          ? texts.of(QuizTextKeys.partageImageProgressionUne, {
              'total': all.length,
            })
          : texts.of(QuizTextKeys.partageImageProgression, {
              'n': earned,
              'total': all.length,
            }),
      imageDiscover: texts.of(QuizTextKeys.partageImageDecouvre),
    ),
    earned,
    all.length,
    texts,
  );
}

/// FunMedUnlock: the coin, « Nouvelle médaille », the progress on 18,
/// « Voir mes médailles » and « Partager ». Opening it marks the medal as
/// seen.
class MedalUnlockPage extends StatelessWidget {
  static const String routeName = '/quiz-medaille-nouvelle';

  final String recitId;
  final QuizServices? services;

  const MedalUnlockPage({super.key, required this.recitId, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(_MedalData, QuizSounds?)>(
      load: () async {
        final data = await _loadMedal(services, recitId);
        await services.medals.markSeen(recitId);
        return (data, await services.activeSounds());
      },
      builder: (context, value, _) {
        final (data, sounds) = value;
        final c = QuizColors.of(context);
        final texts = data.texts;
        final medal = data.medal;
        final total = data.total;
        return QuizStage.medal(
          sounds: sounds,
          child: Scaffold(
            backgroundColor: c.background,
            body: MedalRays(
              opens: true,
              child: SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(Icons.close_rounded, color: c.ink),
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).closeButtonTooltip,
                      ),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: QuizLayout.padding(
                          context,
                          const EdgeInsets.symmetric(horizontal: 24),
                        ),
                        child: Column(
                          children: [
                            const SizedBox(height: 40),
                            MedalCoin(
                              arabic: medal.arabic,
                              number: medal.surah,
                              spins: true,
                            ),
                            const SizedBox(height: 28),
                            QuizStep(
                              order: 0,
                              child: Text(
                                texts.of(QuizTextKeys.bilansMedailleNouvelle),
                                style: QuizTextStyles.poppins(
                                  size: 12,
                                  weight: FontWeight.w700,
                                  letterSpacing: 1.2,
                                  color: c.onGold,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            QuizStep.pop(
                              order: 1,
                              child: Text(
                                medal.title,
                                style: QuizTextStyles.poppins(
                                  size: 34,
                                  weight: FontWeight.w800,
                                  color: c.ink,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            QuizStep(
                              order: 2,
                              child: Text(
                                medal.text,
                                textAlign: TextAlign.center,
                                style: QuizTextStyles.poppins(
                                  size: 15,
                                  height: 1.5,
                                  color: c.inkBody,
                                ),
                              ),
                            ),
                            const SizedBox(height: 22),
                            QuizStep(
                              order: 3,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Flexible(
                                    child: SizedBox(
                                      width: 160,
                                      child: QuizBar(
                                        value: data.earnedCount / total,
                                        height: 8,
                                        color: c.goldDeep,
                                        track: c.track,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    texts.of(
                                      QuizTextKeys.bilansMedailleCompte,
                                      {'n': data.earnedCount, 'total': total},
                                    ),
                                    style: QuizTextStyles.poppins(
                                      size: 14,
                                      weight: FontWeight.w700,
                                      color: c.inkBody,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    QuizColumn(
                      padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          QuizPrimaryButton(
                            label: texts.of(QuizTextKeys.bilansVoirMedailles),
                            onPressed: () => Navigator.of(
                              context,
                            ).pushReplacementNamed(MedalsPage.routeName),
                          ),
                          const SizedBox(height: 12),
                          _OutlineButton(
                            label: texts.of(QuizTextKeys.partagePartager),
                            onPressed: () => Navigator.of(context).pushNamed(
                              MedalSharePage.routeName,
                              arguments: MedalArguments(recitId),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// FunMedaille: the medal earned, its date and three numbers, « Partager
/// ma médaille » and « Rejouer le récit ».
class MedalPage extends StatelessWidget {
  static const String routeName = '/quiz-medaille';

  final String recitId;
  final QuizServices? services;

  const MedalPage({super.key, required this.recitId, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<_MedalData>(
      load: () => _loadMedal(services, recitId),
      builder: (context, data, _) {
        final c = QuizColors.of(context);
        final texts = data.texts;
        final medal = data.medal;
        final earnedAt = medal.earnedAt;
        return Scaffold(
          backgroundColor: c.background,
          body: MedalRays(
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  QuizColumn(
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(
                            Icons.chevron_left_rounded,
                            color: c.ink,
                            size: 28,
                          ),
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).backButtonTooltip,
                        ),
                        Flexible(
                          child: Text(
                            texts.of(QuizTextKeys.bilansMedailleTitrePage),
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
                    child: SingleChildScrollView(
                      padding: QuizLayout.padding(
                        context,
                        const EdgeInsets.symmetric(horizontal: 24),
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: 30),
                          MedalCoin(arabic: medal.arabic, number: medal.surah),
                          const SizedBox(height: 24),
                          if (earnedAt != null)
                            Text(
                              texts.of(QuizTextKeys.bilansMedailleObtenueLe, {
                                'date': medalDate(
                                  earnedAt,
                                  texts,
                                ).toUpperCase(),
                              }),
                              style: QuizTextStyles.poppins(
                                size: 12,
                                weight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: c.onGold,
                              ),
                            ),
                          Text(
                            medal.title,
                            style: QuizTextStyles.poppins(
                              size: 34,
                              weight: FontWeight.w800,
                              color: c.ink,
                            ),
                          ),
                          Text(
                            medal.text,
                            textAlign: TextAlign.center,
                            style: QuizTextStyles.poppins(
                              size: 15,
                              height: 1.5,
                              color: c.inkBody,
                            ),
                          ),
                          if (medal.detail case final detail?)
                            Padding(
                              padding: const EdgeInsets.only(top: 6),
                              child: Text(
                                detail,
                                textAlign: TextAlign.center,
                                style: QuizTextStyles.poppins(
                                  size: 14,
                                  weight: FontWeight.w700,
                                  color: c.green,
                                ),
                              ),
                            ),
                          const SizedBox(height: 18),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                for (final (i, (value, label))
                                    in medal.figures.indexed) ...[
                                  if (i > 0) const SizedBox(width: 8),
                                  _Figure(value: value, label: label),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          BackupReminderButton(
                            label: texts.of(QuizTextKeys.partageSauvegarder),
                            color: c.inkBody,
                          ),
                        ],
                      ),
                    ),
                  ),
                  QuizColumn(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        QuizPrimaryButton(
                          label: texts.of(
                            QuizTextKeys.partagePartagerMaMedaille,
                          ),
                          icon: Icons.ios_share_rounded,
                          onPressed: () => Navigator.of(context).pushNamed(
                            MedalSharePage.routeName,
                            arguments: MedalArguments(recitId),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (medal.surah case final surah?)
                          _OutlineButton(
                            label: texts.of(QuizTextKeys.bilansVoirSourate),
                            onPressed: () => Navigator.of(context).pushNamed(
                              MasteryPage.routeName,
                              arguments: SurahCardArguments(surah),
                            ),
                          )
                        else
                          _OutlineButton(
                            label: texts.of(QuizTextKeys.bilansRejouerRecit),
                            onPressed: () => Navigator.of(context).pushNamed(
                              RecitPage.routeName,
                              arguments: RecitArguments(recitId),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// FunMedailles, limited to the 18 stories (decision Q4): earned, in
/// progress, to win; an earned medal opens FunMedaille.
class MedalsPage extends StatelessWidget {
  static const String routeName = '/quiz-medailles';

  final QuizServices? services;

  /// Opened from the collection: its medals come before the stories.
  final bool surahsFirst;

  const MedalsPage({super.key, this.surahsFirst = false, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(List<RecitMedal>, QuizTexts, SurahCollection?, bool)>(
      load: () async {
        final rules = QuizFeatures(await services.rules.rules());
        return (
          await services.medals(),
          await services.textsRepository.texts(),
          rules.isAvailable(QuizFeature.mastery)
              ? await services.collection?.call()
              : null,
          rules.isAvailable(QuizFeature.collection),
        );
      },
      builder: (context, value, reload) {
        final c = QuizColors.of(context);
        final (medals, texts, collection, opensCollection) = value;
        final earned = medals.where((m) => m.earned).length;
        final next = medals
            .where((m) => m.state == MedalState.inProgress)
            .firstOrNull;
        final surahMedals = [
          if (collection != null)
            ..._surahMedals(
              context,
              collection,
              texts,
              opensCollection && !surahsFirst ? reload : null,
            ),
        ];
        return Scaffold(
          backgroundColor: c.background,
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: QuizColumn(
                    maxWidth: QuizLayout.cards,
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: () => Navigator.of(context).pop(),
                          icon: Icon(
                            Icons.chevron_left_rounded,
                            color: c.ink,
                            size: 28,
                          ),
                          tooltip: MaterialLocalizations.of(
                            context,
                          ).backButtonTooltip,
                        ),
                        Flexible(
                          child: Text(
                            texts.of(QuizTextKeys.bilansMedaillesTitre),
                            style: QuizTextStyles.poppins(
                              size: 20,
                              weight: FontWeight.w700,
                              color: c.ink,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (surahsFirst) ...surahMedals,
                SliverPadding(
                  padding: QuizLayout.padding(
                    context,
                    const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    maxWidth: QuizLayout.cards,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: c.surface,
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            texts.of(QuizTextKeys.bilansMedaillesGroupe),
                            style: QuizTextStyles.poppins(
                              size: 14,
                              weight: FontWeight.w700,
                              color: c.inkSecondary,
                            ),
                          ),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '$earned',
                                style: QuizTextStyles.poppins(
                                  size: 36,
                                  weight: FontWeight.w800,
                                  color: c.ink,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Text(
                                    texts.of(QuizTextKeys.bilansMedaillesSur, {
                                      'total': medals.length,
                                    }),
                                    style: QuizTextStyles.poppins(
                                      color: c.inkSecondary,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Text(
                            texts.of(QuizTextKeys.bilansMedaillesRegle),
                            style: QuizTextStyles.poppins(
                              size: 13,
                              color: c.inkMuted,
                            ),
                          ),
                          if (next != null) ...[
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${texts.of(QuizTextKeys.bilansMedailleProchaine)} · ${next.recit.character}',
                                    style: QuizTextStyles.poppins(
                                      size: 14,
                                      weight: FontWeight.w600,
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                                QuizTextButton(
                                  label: texts.of(QuizTextKeys.bilansReprendre),
                                  color: c.green,
                                  onPressed: () async {
                                    await Navigator.of(context).pushNamed(
                                      RecitPage.routeName,
                                      arguments: RecitArguments(next.recit.id),
                                    );
                                    reload();
                                  },
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: QuizLayout.padding(
                    context,
                    const EdgeInsets.all(20),
                    maxWidth: QuizLayout.cards,
                  ),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: _medalColumns(context),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: _medalTileHeight(context),
                    ),
                    delegate: SliverChildBuilderDelegate(
                      (context, index) => _MedalTile(
                        medal: medals[index],
                        texts: texts,
                        onTap: medals[index].earned
                            ? () => Navigator.of(context).pushNamed(
                                MedalPage.routeName,
                                arguments: MedalArguments(
                                  medals[index].recit.id,
                                ),
                              )
                            : null,
                      ),
                      childCount: medals.length,
                    ),
                  ),
                ),
                if (!surahsFirst) ...surahMedals,
              ],
            ),
          ),
        );
      },
    );
  }

  /// The medals of the surahs: only the earned ones, as 114 coins to win
  /// would hide them. The collection shows the others: [onReturn] is called
  /// when the player is back from it, null when it is not offered.
  List<Widget> _surahMedals(
    BuildContext context,
    SurahCollection collection,
    QuizTexts texts,
    VoidCallback? onReturn,
  ) {
    final c = QuizColors.of(context);
    final earned = [
      for (final surah in collection.surahs)
        if (surah.medalAt != null) surah,
    ];
    return [
      SliverPadding(
        padding: QuizLayout.padding(
          context,
          const EdgeInsets.fromLTRB(20, 4, 20, 0),
          maxWidth: QuizLayout.cards,
        ),
        sliver: SliverToBoxAdapter(
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  texts.of(QuizTextKeys.bilansMedaillesGroupeSourates),
                  style: QuizTextStyles.poppins(
                    size: 14,
                    weight: FontWeight.w700,
                    color: c.inkSecondary,
                  ),
                ),
                Text(
                  '${earned.length} '
                  '${texts.of(QuizTextKeys.bilansMedaillesSur, {'total': collection.surahs.length})}',
                  style: QuizTextStyles.poppins(
                    size: 24,
                    weight: FontWeight.w800,
                    color: c.ink,
                  ),
                ),
                Text(
                  texts.of(
                    earned.isEmpty
                        ? QuizTextKeys.bilansMedaillesSouratesVide
                        : QuizTextKeys.bilansMedaillesRegleSourates,
                  ),
                  style: QuizTextStyles.poppins(size: 13, color: c.inkMuted),
                ),
                if (onReturn != null)
                  QuizTextButton(
                    label: texts.of(QuizTextKeys.jeuxCollectionTitre),
                    color: c.green,
                    onPressed: () async {
                      await Navigator.of(
                        context,
                      ).pushNamed(CollectionPage.routeName);
                      onReturn();
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: QuizLayout.padding(
          context,
          const EdgeInsets.all(20),
          maxWidth: QuizLayout.cards,
        ),
        sliver: SliverGrid.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: _medalColumns(context),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            mainAxisExtent: _medalTileHeight(context),
          ),
          itemCount: earned.length,
          itemBuilder: (context, i) => _Tile(
            arabic: quran.getSurahNameArabic(earned[i].surah),
            number: earned[i].surah,
            title: earned[i].name,
            subtitle: texts.of(QuizTextKeys.bilansMedailleObtenueCourt, {
              'date': medalDate(earned[i].medalAt!, texts),
            }),
            onTap: () => Navigator.of(context).pushNamed(
              MedalPage.routeName,
              arguments: MedalArguments.surah(earned[i].surah),
            ),
          ),
        ),
      ),
    ];
  }
}

class _MedalTile extends StatelessWidget {
  final RecitMedal medal;
  final QuizTexts texts;
  final VoidCallback? onTap;

  const _MedalTile({required this.medal, required this.texts, this.onTap});

  @override
  Widget build(BuildContext context) {
    final earnedAt = medal.earnedAt;
    final sub = switch (medal.state) {
      MedalState.earned =>
        earnedAt == null
            ? texts.of(QuizTextKeys.bilansMedailleObtenue)
            : texts.of(QuizTextKeys.bilansMedailleObtenueCourt, {
                'date': medalDate(earnedAt, texts),
              }),
      MedalState.inProgress =>
        medal.mancheCount == 1
            ? texts.of(QuizTextKeys.bilansMedailleManchesFaitesUne, {
                'm': medal.finishedCount,
              })
            : texts.of(QuizTextKeys.bilansMedailleManchesFaites, {
                'm': medal.finishedCount,
                'total': medal.mancheCount,
              }),
      MedalState.locked => texts.of(QuizTextKeys.bilansMedailleAGagner),
    };
    return _Tile(
      arabic: medal.recit.nameAr,
      muted: !medal.earned,
      title: medal.recit.character,
      subtitle: sub,
      onTap: onTap,
    );
  }
}

/// A medal of the grid: the coin, its name, its date or what is left.
class _Tile extends StatelessWidget {
  final String arabic;
  final int? number;
  final bool muted;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _Tile({
    required this.arabic,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.number,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Semantics(
      button: onTap != null,
      label: title,
      child: GestureDetector(
        onTap: switch (onTap) {
          null => null,
          final open => () => QuizPageRoute.openFrom(context, open),
        },
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              MedalCoin(arabic: arabic, number: number, size: 64, muted: muted),
              const SizedBox(height: 4),
              Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: QuizTextStyles.poppins(
                  size: 13,
                  weight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              Flexible(
                child: Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: QuizTextStyles.poppins(size: 11, color: c.inkMuted),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// FunMedShare: the 9:16 image and « Partager l’image » (system share
/// sheet, which also offers to save the image; decision Q5).
class MedalSharePage extends StatefulWidget {
  static const String routeName = '/quiz-medaille-partage';

  final String recitId;
  final QuizServices? services;

  const MedalSharePage({super.key, required this.recitId, this.services});

  @override
  State<MedalSharePage> createState() => _MedalSharePageState();
}

class _MedalSharePageState extends State<MedalSharePage> {
  final GlobalKey _imageKey = GlobalKey();
  final GlobalKey _buttonKey = GlobalKey();
  bool _sharing = false;

  /// Where the share sheet comes from: required by iOS (iPad, and iPhone
  /// on recent versions).
  Rect _origin() {
    final box = _buttonKey.currentContext?.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      return box.localToGlobal(Offset.zero) & box.size;
    }
    final size = MediaQuery.sizeOf(context);
    return Rect.fromLTWH(size.width / 2, size.height / 2, 1, 1);
  }

  /// The image is 270 × 480 logical pixels, captured at 4× (1080 × 1920).
  static const Size imageSize = Size(270, 480);

  Future<void> _share(_MedalData data) async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final file = await renderMedalImage(_imageKey, data.medal.id);
      if (file == null) return;
      final result = await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: data.medal.shareText,
        sharePositionOrigin: _origin(),
      );
      analytics.logEvent(AnalyticsEvents.contentShare, {
        'content': 'medal',
        'status': result.status.name,
      });
    } catch (e) {
      debugPrint('MedalShare: not shared — $e');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final services = widget.services ?? QuizServices.registered;
    return QuizLoading<_MedalData>(
      load: () => _loadMedal(services, widget.recitId),
      builder: (context, data, _) {
        final c = QuizColors.of(context);
        final texts = data.texts;
        return Scaffold(
          backgroundColor: c.background,
          body: SafeArea(
            // Scrolls when a large system font leaves no room.
            child: ListView(
              children: [
                QuizColumn(
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(),
                        icon: Icon(
                          Icons.chevron_left_rounded,
                          color: c.ink,
                          size: 28,
                        ),
                        tooltip: MaterialLocalizations.of(
                          context,
                        ).backButtonTooltip,
                      ),
                      Flexible(
                        child: Text(
                          texts.of(QuizTextKeys.partageEcranTitre),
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
                SizedBox(
                  height: MediaQuery.sizeOf(context).height * 0.55,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: RepaintBoundary(
                          key: _imageKey,
                          child: MedalShareImage(
                            medal: data.medal,
                            texts: texts,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                QuizColumn(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                  child: Text(
                    texts.of(QuizTextKeys.partageEcranTexte),
                    textAlign: TextAlign.center,
                    style: QuizTextStyles.poppins(
                      size: 13,
                      color: c.inkSecondary,
                    ),
                  ),
                ),
                QuizColumn(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
                  child: QuizPrimaryButton(
                    key: _buttonKey,
                    label: texts.of(QuizTextKeys.partageBoutonPartager),
                    icon: Icons.ios_share_rounded,
                    onPressed: _sharing ? null : () => _share(data),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Captures the widget under [key] as a 1080 × 1920 PNG in the temporary
/// folder; null when it is not laid out.
Future<File?> renderMedalImage(GlobalKey key, String recitId) async {
  final boundary = key.currentContext?.findRenderObject();
  if (boundary is! RenderRepaintBoundary) return null;
  final width = boundary.size.width;
  if (width == 0) return null;
  final image = await boundary.toImage(pixelRatio: 1080 / width);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (bytes == null) return null;
  final dir = await getTemporaryDirectory();
  final file = File(p.join(dir.path, 'medaille-$recitId.png'));
  await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
  return file;
}

/// MedShareImage: the 9:16 picture shared (270 × 480, captured at 4×).
/// Always in the light colours: whoever receives it does not know the theme
/// of the sender.
class MedalShareImage extends StatelessWidget {
  final MedalView medal;
  final QuizTexts texts;

  const MedalShareImage({super.key, required this.medal, required this.texts});

  @override
  Widget build(BuildContext context) {
    const c = QuizColors.light;
    // A picture: its layout never follows the system font size, and its
    // rays stay inside it.
    return Theme(
      data: ThemeData.light(),
      child: ClipRect(
        child: MediaQuery.withNoTextScaling(
          child: SizedBox(
            width: _MedalSharePageState.imageSize.width,
            height: _MedalSharePageState.imageSize.height,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.background, c.halo],
                ),
              ),
              child: MedalRays(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 20,
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: Image.asset(
                              'assets/icon/app_icon.png',
                              width: 22,
                              height: 22,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            texts.of(QuizTextKeys.partageImageApp),
                            style: QuizTextStyles.poppins(
                              size: 13,
                              weight: FontWeight.w700,
                              color: c.greenInk,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      MedalCoin(
                        arabic: medal.arabic,
                        number: medal.surah,
                        size: 140,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        texts.of(QuizTextKeys.partageImageTitre),
                        style: QuizTextStyles.poppins(
                          size: 10,
                          weight: FontWeight.w700,
                          letterSpacing: 1.2,
                          color: c.onGold,
                        ),
                      ),
                      Text(
                        medal.title,
                        style: QuizTextStyles.poppins(
                          size: 28,
                          weight: FontWeight.w800,
                          color: c.ink,
                        ),
                      ),
                      Text(
                        medal.imageLine,
                        textAlign: TextAlign.center,
                        style: QuizTextStyles.poppins(
                          size: 11,
                          color: c.inkBody,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        medal.imageDiscover,
                        textAlign: TextAlign.center,
                        style: QuizTextStyles.poppins(
                          size: 10,
                          color: c.inkMuted,
                        ),
                      ),
                      Text(
                        texts.of(QuizTextKeys.partageImageBas),
                        textAlign: TextAlign.center,
                        style: QuizTextStyles.poppins(
                          size: 11,
                          weight: FontWeight.w700,
                          color: c.greenInk,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Room for the coin, then for two lines of name and two of date.
double _medalTileHeight(BuildContext context) =>
    94 + (76 * _nameScale(context)).clamp(76, 200);

/// How much larger the names are drawn. Android enlarges small text more than
/// big text, so this is measured at the size of the names.
double _nameScale(BuildContext context) =>
    MediaQuery.textScalerOf(context).scale(14) / 14;

/// Three medals per row on a phone, more on a wide window. Two when the text is
/// too large for the names to hold in a third of the screen.
int _medalColumns(BuildContext context) => QuizLayout.columns(
  context,
  tile: 150,
  atLeast:
      (MediaQuery.sizeOf(context).width - 64) / 3 < 80 * _nameScale(context)
      ? 2
      : 3,
  atMost: 4,
);

class _Figure extends StatelessWidget {
  final String value;
  final String label;

  const _Figure({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            FittedBox(
              child: Text(
                value,
                style: QuizTextStyles.poppins(
                  size: 20,
                  weight: FontWeight.w800,
                  color: c.greenInk,
                ),
              ),
            ),
            Text(
              label,
              textAlign: TextAlign.center,
              style: QuizTextStyles.poppins(size: 12, color: c.inkSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _OutlineButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;

  const _OutlineButton({required this.label, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        side: BorderSide(color: c.border, width: 1.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      ),
      child: Text(
        label,
        style: QuizTextStyles.poppins(
          size: 16,
          weight: FontWeight.w700,
          color: c.ink,
        ),
      ),
    );
  }
}
