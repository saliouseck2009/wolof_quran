import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/analytics/analytics.dart';
import '../../../core/quiz/quiz_config.dart';
import '../../../domain/entities/reminders/reminder_card.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'reminder_texts.dart';
import 'reminder_widgets.dart';

/// FunRappelShare: the 9:16 picture of a reminder or an invocation, shared
/// with the store links in the message. Only « Partager l'image » (Q9).
class ReminderSharePage extends StatefulWidget {
  const ReminderSharePage({super.key, required this.card});

  final ReminderCard card;

  @override
  State<ReminderSharePage> createState() => _ReminderSharePageState();
}

class _ReminderSharePageState extends State<ReminderSharePage> {
  final GlobalKey _imageKey = GlobalKey();
  final GlobalKey _buttonKey = GlobalKey();
  bool _sharing = false;

  Rect _origin() {
    final box = _buttonKey.currentContext?.findRenderObject();
    if (box is RenderBox && box.hasSize) {
      return box.localToGlobal(Offset.zero) & box.size;
    }
    final size = MediaQuery.sizeOf(context);
    return Rect.fromLTWH(size.width / 2, size.height / 2, 1, 1);
  }

  Future<void> _share() async {
    if (_sharing) return;
    final l = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final card = widget.card;
    setState(() => _sharing = true);
    try {
      final file = await renderReminderImage(_imageKey, card.id);
      if (file == null) return;
      final result = await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png')],
        text: l.reminderShareMessage(
          card.title,
          reminderReference(card, locale),
          quizStoreUrlAndroid,
          quizStoreUrlIos,
        ),
        sharePositionOrigin: _origin(),
      );
      analytics.logEvent(AnalyticsEvents.contentShare, {
        'content': card.kind.name,
        'status': result.status.name,
      });
    } catch (e) {
      debugPrint('ReminderShare: not shared — $e');
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final invocation = widget.card.kind == ReminderKind.invocation;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          invocation ? l.reminderShareInvocationTitle : l.reminderShareTitle,
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
          children: [
            Center(
              child: FittedBox(
                child: RepaintBoundary(
                  key: _imageKey,
                  child: ReminderShareImage(card: widget.card),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l.reminderShareLinksNote,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: _buttonKey,
              onPressed: _sharing ? null : _share,
              icon: const Icon(Icons.ios_share),
              label: Text(l.reminderShareImage),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
                textStyle: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Captures the widget under [key] as a 1080 × 1920 PNG in the temporary
/// folder; null when it is not laid out.
Future<File?> renderReminderImage(GlobalKey key, String cardId) async {
  final boundary = key.currentContext?.findRenderObject();
  if (boundary is! RenderRepaintBoundary) return null;
  final width = boundary.size.width;
  if (width == 0) return null;
  final image = await boundary.toImage(pixelRatio: 1080 / width);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  if (bytes == null) return null;
  final dir = await getTemporaryDirectory();
  final file = File(p.join(dir.path, 'rappel-$cardId.png'));
  await file.writeAsBytes(bytes.buffer.asUint8List(), flush: true);
  return file;
}

/// The 9:16 picture, 270 × 480 logical pixels (captured at 4×). A passage
/// too long for it keeps the Arabic and the reference only, made smaller
/// until it fits.
class ReminderShareImage extends StatelessWidget {
  const ReminderShareImage({super.key, required this.card});

  static const Size size = Size(270, 480);

  /// Above this, the translation is left out of the picture.
  static const int maxTranslationLength = 320;

  final ReminderCard card;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context).languageCode;
    final showTranslation =
        card.translation.isNotEmpty &&
        card.translation.length <= maxTranslationLength;
    return MediaQuery.withNoTextScaling(
      child: Container(
        width: size.width,
        height: size.height,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [ReminderColors.green, ReminderColors.deep],
          ),
        ),
        child: Column(
          children: [
            Text(
              (card.kind == ReminderKind.invocation
                      ? l.reminderShareInvocationHeader
                      : l.reminderShareHeader)
                  .toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: ReminderColors.gold,
                fontSize: 9,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: SizedBox(
                    width: size.width - 40,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ReminderArabic(card.arabic, size: 22),
                        if (showTranslation) ...[
                          const SizedBox(height: 10),
                          Text(
                            card.translation,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: ReminderColors.text,
                              fontSize: 10.5,
                              height: 1.5,
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        Text(
                          reminderReference(card, locale).toUpperCase(),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: ReminderColors.gold,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const Divider(color: Color(0x40FFFFFF), height: 16),
            Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.asset(
                    'assets/icon/app_icon.png',
                    width: 26,
                    height: 26,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Coran Wolof',
                        style: TextStyle(
                          color: ReminderColors.text,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        l.reminderStoresLine,
                        style: const TextStyle(
                          color: ReminderColors.soft,
                          fontSize: 8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
