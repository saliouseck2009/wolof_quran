import 'package:flutter/gestures.dart' show Drag;
import 'package:flutter/material.dart';

import '../../../core/helpers/hafs_text.dart';
import '../../../core/navigation/surah_detail_arguments.dart';
import '../../../domain/entities/reminders/reminder_card.dart';
import '../../../l10n/generated/app_localizations.dart';
import 'reminder_services.dart';
import 'reminder_share_page.dart';
import 'reminder_tafsir_sheet.dart';

/// Colours of the reminder screens (FunRappelFeed, FunDuaCard).
abstract final class ReminderColors {
  static const deep = Color(0xFF0B4A3E);
  static const green = Color(0xFF00695F);
  static const gold = Color(0xFFF2D27A);
  static const goldInk = Color(0xFF5C4300);
  static const chip = Color(0x33F2D27A);
  static const round = Color(0x26FFFFFF);
  static const text = Colors.white;
  static const soft = Color(0xD9FFFFFF);

  static const background = BoxDecoration(
    gradient: LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [green, deep],
    ),
  );
}

/// Arabic text of a card, in the Quran font.
class ReminderArabic extends StatelessWidget {
  const ReminderArabic(
    this.text, {
    super.key,
    this.size = 27,
    this.color = ReminderColors.gold,
  });

  final String text;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Text(
    hafsText(text),
    textAlign: TextAlign.center,
    textDirection: TextDirection.rtl,
    style: TextStyle(
      fontFamily: 'Hafs',
      fontSize: size,
      height: 1.8,
      color: color,
    ),
  );
}

/// A pill on the green card: theme, who said an invocation.
class ReminderChip extends StatelessWidget {
  const ReminderChip(this.label, {super.key, this.gold = true});

  final String label;
  final bool gold;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: gold ? ReminderColors.chip : ReminderColors.round,
      borderRadius: BorderRadius.circular(999),
    ),
    child: Text(
      label,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: gold ? ReminderColors.gold : ReminderColors.text,
        fontSize: 13,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

/// A round action with its label under it (Gardé, Partager, Coran…).
class ReminderRoundAction extends StatelessWidget {
  const ReminderRoundAction({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
    this.size = 52,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool highlighted;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    onTap: onTap,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: size,
              height: size,
              decoration: BoxDecoration(
                color: highlighted ? ReminderColors.gold : ReminderColors.round,
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                color: highlighted
                    ? ReminderColors.goldInk
                    : ReminderColors.text,
              ),
            ),
            const SizedBox(height: 6),
            SizedBox(
              width: size + 24,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  style: const TextStyle(
                    color: ReminderColors.text,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// The text of a card in a vertical pager. A text longer than the screen
/// scrolls first; the same gesture past its end then moves the pager, as it
/// does on a short card.
class ReminderCardScroll extends StatefulWidget {
  const ReminderCardScroll({
    super.key,
    required this.padding,
    required this.child,
  });

  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  State<ReminderCardScroll> createState() => _ReminderCardScrollState();
}

class _ReminderCardScrollState extends State<ReminderCardScroll> {
  /// The gesture handed over to the pager, until the finger is lifted.
  Drag? _pagerDrag;

  bool _onScroll(ScrollNotification notification) {
    if (notification case OverscrollNotification(
      :final overscroll,
      dragDetails: final details?,
    )) {
      _pagerDrag ??= Scrollable.maybeOf(context)?.position.drag(
        DragStartDetails(globalPosition: details.globalPosition),
        () => _pagerDrag = null,
      );
      _pagerDrag?.update(
        DragUpdateDetails(
          globalPosition: details.globalPosition,
          delta: Offset(0, -overscroll),
          primaryDelta: -overscroll,
        ),
      );
    } else if (notification is ScrollEndNotification) {
      _pagerDrag?.end(notification.dragDetails ?? DragEndDetails());
    }
    return false;
  }

  @override
  Widget build(BuildContext context) => ScrollConfiguration(
    behavior: ScrollConfiguration.of(context).copyWith(overscroll: false),
    child: NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: SingleChildScrollView(
        // The bounce of an iPhone would keep the gesture for itself.
        physics: const ClampingScrollPhysics(),
        padding: widget.padding,
        child: widget.child,
      ),
    ),
  );
}

/// The heart: keeps or un-keeps a card, starting from its saved state.
class ReminderKeepAction extends StatefulWidget {
  const ReminderKeepAction({
    super.key,
    required this.card,
    required this.services,
    this.size = 52,
  });

  final ReminderCard card;
  final ReminderServices services;
  final double size;

  @override
  State<ReminderKeepAction> createState() => _ReminderKeepActionState();
}

class _ReminderKeepActionState extends State<ReminderKeepAction> {
  bool? _kept;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Read again on the way back from another page: « Mes rappels » may have
    // removed the card.
    if (ModalRoute.isCurrentOf(context) ?? true) _read();
  }

  Future<void> _read() async {
    final kept = await widget.services.repository.isKept(widget.card.id);
    if (mounted && kept != _kept) setState(() => _kept = kept);
  }

  Future<void> _toggle() async {
    final kept = !(_kept ?? false);
    setState(() => _kept = kept);
    await widget.services.repository.setKept(
      widget.card.id,
      kept ? DateTime.now() : null,
      kind: widget.card.kind,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final kept = _kept ?? false;
    return ReminderRoundAction(
      icon: kept ? Icons.favorite : Icons.favorite_border,
      label: kept ? l.reminderKept : l.reminderKeep,
      highlighted: kept,
      size: widget.size,
      onTap: _kept == null ? null : _toggle,
    );
  }
}

/// « Écouter » / « Arrêter »: the recitation of the card.
class ReminderListenButton extends StatelessWidget {
  const ReminderListenButton({
    super.key,
    required this.card,
    required this.services,
    this.round = false,
  });

  final ReminderCard card;
  final ReminderServices services;

  /// Round, as on FunDuaCard, instead of the wide FunRappelFeed button.
  final bool round;

  String get _key => 'recitation:${card.id}';

  Future<void> _toggle(BuildContext context) async {
    final audio = services.audio;
    if (audio.playing.value == _key) {
      await audio.stop();
      return;
    }
    final messenger = ScaffoldMessenger.maybeOf(context);
    final message = AppLocalizations.of(context)!.reminderRecitationUnavailable;
    final ok = await audio.playRecitation(
      card.id,
      card.surah,
      card.startAyah,
      card.endAyah,
    );
    if (!ok) {
      messenger
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return ValueListenableBuilder<String?>(
      valueListenable: services.audio.playing,
      builder: (context, playing, _) {
        final active = playing == _key;
        final icon = active ? Icons.stop_rounded : Icons.play_arrow_rounded;
        final label = active ? l.reminderStop : l.reminderListen;
        if (round) {
          return ReminderRoundAction(
            icon: icon,
            label: label,
            highlighted: true,
            onTap: () => _toggle(context),
          );
        }
        return FilledButton.icon(
          onPressed: () => _toggle(context),
          icon: Icon(icon),
          label: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
          style: FilledButton.styleFrom(
            backgroundColor: ReminderColors.gold,
            foregroundColor: ReminderColors.goldInk,
            minimumSize: const Size(0, 52),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
          ),
        );
      },
    );
  }
}

/// Opens the Wolof tafsir of the card's verses.
Future<void> openReminderTafsir(
  BuildContext context,
  ReminderCard card,
  ReminderServices services,
) => showReminderTafsirSheet(context, card: card, services: services);

/// Opens the share screen of the card.
Future<void> openReminderShare(BuildContext context, ReminderCard card) =>
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ReminderSharePage(card: card)),
    );

/// Opens the verses in the Quran reader of the app.
void openReminderInQuran(BuildContext context, ReminderCard card) {
  Navigator.of(context).pushNamed(
    '/surah-detail',
    arguments: SurahDetailArguments(
      surahNumber: card.surah,
      initialAyahNumber: card.startAyah,
    ),
  );
}
