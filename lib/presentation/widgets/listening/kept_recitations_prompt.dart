import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/navigation/app_routes.dart';
import '../../../core/services/audio_player_service.dart';
import '../../../domain/entities/audio_mode.dart';
import '../../../domain/repositories/kept_recitations_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../settings/settings_sheet.dart';

/// Asks once, the first time a recitation of Quran Foundation is heard,
/// whether what is heard may stay on the phone more than a week. Closing the
/// sheet without an answer is a no: nothing stays without a yes.
class KeptRecitationsPrompt extends StatefulWidget {
  const KeptRecitationsPrompt({
    super.key,
    required this.playing,
    required this.repository,
    required this.child,
    this.navigatorKey,
  });

  final Stream<PlayingAudioInfo?> playing;
  final KeptRecitationsRepository repository;
  final GlobalKey<NavigatorState>? navigatorKey;
  final Widget child;

  @override
  State<KeptRecitationsPrompt> createState() => _KeptRecitationsPromptState();
}

class _KeptRecitationsPromptState extends State<KeptRecitationsPrompt>
    with WidgetsBindingObserver {
  late final StreamSubscription<PlayingAudioInfo?> _playing;
  bool _isAsking = false;

  /// Heard while the app was not on the screen: asked when it comes back.
  bool _isWaiting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _playing = widget.playing.listen((audio) {
      if (audio != null && isFoundationVoice(audio.reciterId)) _ask();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _isWaiting) _ask();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _playing.cancel();
    super.dispose();
  }

  Future<void> _ask() async {
    if (_isAsking || !mounted || widget.repository.keepsListened != null) {
      return;
    }
    final state = WidgetsBinding.instance.lifecycleState;
    final navigator =
        (widget.navigatorKey ?? AppRoutes.navigatorKey).currentContext;
    if (navigator == null ||
        (state != null && state != AppLifecycleState.resumed)) {
      _isWaiting = true;
      return;
    }
    _isAsking = true;
    _isWaiting = false;
    try {
      final keeps = await showKeptRecitationsSheet(navigator);
      await widget.repository.setKeepsListened(keeps ?? false);
    } finally {
      _isAsking = false;
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

Future<bool?> showKeptRecitationsSheet(BuildContext context) {
  final l = AppLocalizations.of(context)!;
  return showSettingsSheet<bool>(
    context: context,
    title: l.keptRecitationsTitle,
    subtitle: l.keptRecitationsBody,
    builder: (sheetContext) {
      final colorScheme = Theme.of(sheetContext).colorScheme;
      // Both answers look the same: neither is pushed.
      final style = OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        foregroundColor: colorScheme.onSurface,
        side: BorderSide(color: colorScheme.outline),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      );
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            // In line with the title.
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l.keptRecitationsNote,
              style: TextStyle(
                fontSize: 14,
                height: 1.5,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            style: style,
            onPressed: () => Navigator.of(sheetContext).pop(true),
            child: Text(l.keptRecitationsYes),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            style: style,
            onPressed: () => Navigator.of(sheetContext).pop(false),
            child: Text(l.keptRecitationsNo),
          ),
        ],
      );
    },
  );
}
