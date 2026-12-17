import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/navigation/quiz_arguments.dart';
import '../../../core/quiz/quiz_colors.dart';
import '../../../domain/entities/quiz/quiz_texts.dart';
import '../../../domain/usecases/quiz/medal_usecases.dart';
import '../../widgets/quiz/medal_coin.dart';
import '../../widgets/quiz/quiz_buttons.dart';
import '../../widgets/quiz/quiz_text_styles.dart';
import 'quiz_loading.dart';
import 'quiz_services.dart';
import 'recit_page.dart';

/// « 11 novembre ».
String medalDate(DateTime at) =>
    DateFormat('d MMMM', 'fr').format(at.toLocal());

class _MedalData {
  final RecitMedal medal;
  final List<RecitMedal> all;
  final QuizTexts texts;

  const _MedalData(this.medal, this.all, this.texts);

  int get earnedCount => all.where((m) => m.earned).length;
}

Future<_MedalData> _loadMedal(QuizServices services, String recitId) async {
  final all = await services.medals();
  return _MedalData(
    all.firstWhere((m) => m.recit.id == recitId),
    all,
    await services.textsRepository.texts(),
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
    return QuizLoading<_MedalData>(
      load: () async {
        final data = await _loadMedal(services, recitId);
        await services.medals.markSeen(recitId);
        return data;
      },
      builder: (context, data, _) {
        final c = QuizColors.of(context);
        final texts = data.texts;
        final medal = data.medal;
        final total = data.all.length;
        return Scaffold(
          backgroundColor: c.background,
          body: MedalRays(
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
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          const SizedBox(height: 40),
                          MedalCoin(arabic: medal.recit.nameAr),
                          const SizedBox(height: 28),
                          Text(
                            texts.of(QuizTextKeys.bilansMedailleNouvelle),
                            style: QuizTextStyles.poppins(
                              size: 12,
                              weight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: c.onGold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            medal.recit.character,
                            style: QuizTextStyles.poppins(
                              size: 34,
                              weight: FontWeight.w800,
                              color: c.ink,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            texts.of(QuizTextKeys.bilansMedailleTexte, {
                              'prophete': medal.recit.character,
                            }),
                            textAlign: TextAlign.center,
                            style: QuizTextStyles.poppins(
                              size: 15,
                              height: 1.5,
                              color: c.inkBody,
                            ),
                          ),
                          const SizedBox(height: 22),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Flexible(
                                child: SizedBox(
                                  width: 160,
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                      value: data.earnedCount / total,
                                      minHeight: 8,
                                      color: c.goldDeep,
                                      backgroundColor: c.track,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Text(
                                texts.of(QuizTextKeys.bilansMedailleCompte, {
                                  'n': data.earnedCount,
                                  'total': total,
                                }),
                                style: QuizTextStyles.poppins(
                                  size: 14,
                                  weight: FontWeight.w700,
                                  color: c.inkBody,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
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
                  Row(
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
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          const SizedBox(height: 30),
                          MedalCoin(arabic: medal.recit.nameAr),
                          const SizedBox(height: 24),
                          if (earnedAt != null)
                            Text(
                              texts.of(QuizTextKeys.bilansMedailleObtenueLe, {
                                'date': medalDate(earnedAt).toUpperCase(),
                              }),
                              style: QuizTextStyles.poppins(
                                size: 12,
                                weight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: c.onGold,
                              ),
                            ),
                          Text(
                            medal.recit.character,
                            style: QuizTextStyles.poppins(
                              size: 34,
                              weight: FontWeight.w800,
                              color: c.ink,
                            ),
                          ),
                          Text(
                            texts.of(QuizTextKeys.bilansMedailleTexte, {
                              'prophete': medal.recit.character,
                            }),
                            textAlign: TextAlign.center,
                            style: QuizTextStyles.poppins(
                              size: 15,
                              height: 1.5,
                              color: c.inkBody,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            children: [
                              _Figure(
                                value:
                                    '${medal.stars} / ${medal.recit.maxStars}',
                                label: texts.of(
                                  QuizTextKeys.bilansMedailleEtoiles,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _Figure(
                                value:
                                    '${medal.foundAlone} / ${medal.recit.questionCount}',
                                label: texts.of(
                                  QuizTextKeys.bilansMedailleTrouveesSeul,
                                ),
                              ),
                              const SizedBox(width: 8),
                              _Figure(
                                value: medal.recit.surahs.join(' · '),
                                label: texts.of(
                                  QuizTextKeys.bilansMedailleSourates,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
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

  const MedalsPage({super.key, this.services});

  @override
  Widget build(BuildContext context) {
    final services = this.services ?? QuizServices.registered;
    return QuizLoading<(List<RecitMedal>, QuizTexts)>(
      load: () async =>
          (await services.medals(), await services.textsRepository.texts()),
      builder: (context, value, reload) {
        final c = QuizColors.of(context);
        final (medals, texts) = value;
        final earned = medals.where((m) => m.earned).length;
        final next = medals
            .where((m) => m.state == MedalState.inProgress)
            .firstOrNull;
        return Scaffold(
          backgroundColor: c.background,
          body: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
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
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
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
                  padding: const EdgeInsets.all(20),
                  sliver: SliverGrid(
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 3,
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      mainAxisExtent: MediaQuery.textScalerOf(
                        context,
                      ).scale(150).clamp(150, 260),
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
              ],
            ),
          ),
        );
      },
    );
  }
}

class _MedalTile extends StatelessWidget {
  final RecitMedal medal;
  final QuizTexts texts;
  final VoidCallback? onTap;

  const _MedalTile({required this.medal, required this.texts, this.onTap});

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    final earnedAt = medal.earnedAt;
    final sub = switch (medal.state) {
      MedalState.earned =>
        earnedAt == null
            ? texts.of(QuizTextKeys.bilansMedailleObtenue)
            : texts.of(QuizTextKeys.bilansMedailleObtenueCourt, {
                'date': medalDate(earnedAt),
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
    return Semantics(
      button: onTap != null,
      label: medal.recit.character,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              MedalCoin(
                arabic: medal.recit.nameAr,
                size: 64,
                muted: !medal.earned,
              ),
              const SizedBox(height: 4),
              Text(
                medal.recit.character,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: QuizTextStyles.poppins(
                  size: 13,
                  weight: FontWeight.w700,
                  color: c.ink,
                ),
              ),
              Flexible(
                child: Text(
                  sub,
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
      final file = await renderMedalImage(_imageKey, data.medal.recit.id);
      if (file == null) return;
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: data.texts.of(QuizTextKeys.partageMessageRecit, {
          'prophete': data.medal.recit.character,
        }),
        sharePositionOrigin: _origin(),
      );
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
                Row(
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
                            earnedCount: data.earnedCount,
                            total: data.all.length,
                            texts: texts,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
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
                Padding(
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
class MedalShareImage extends StatelessWidget {
  final RecitMedal medal;
  final int earnedCount;
  final int total;
  final QuizTexts texts;

  const MedalShareImage({
    super.key,
    required this.medal,
    required this.earnedCount,
    required this.total,
    required this.texts,
  });

  @override
  Widget build(BuildContext context) {
    final c = QuizColors.of(context);
    // A picture: its layout never follows the system font size, and its
    // rays stay inside it.
    return ClipRect(
      child: MediaQuery.withNoTextScaling(
        child: SizedBox(
          width: _MedalSharePageState.imageSize.width,
          height: _MedalSharePageState.imageSize.height,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [c.background, const Color(0xFFFFF4D6)],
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
                            color: c.greenDark,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    MedalCoin(arabic: medal.recit.nameAr, size: 140),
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
                      medal.recit.character,
                      style: QuizTextStyles.poppins(
                        size: 28,
                        weight: FontWeight.w800,
                        color: c.ink,
                      ),
                    ),
                    Text(
                      earnedCount == 1
                          ? texts.of(QuizTextKeys.partageImageProgressionUne, {
                              'total': total,
                            })
                          : texts.of(QuizTextKeys.partageImageProgression, {
                              'n': earnedCount,
                              'total': total,
                            }),
                      textAlign: TextAlign.center,
                      style: QuizTextStyles.poppins(size: 11, color: c.inkBody),
                    ),
                    const Spacer(),
                    Text(
                      texts.of(QuizTextKeys.partageImageDecouvre),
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
                        color: c.greenDark,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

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
                  color: c.greenDark,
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
