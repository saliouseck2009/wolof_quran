import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/repositories/audio_cache_repository.dart';
import '../../../l10n/generated/app_localizations.dart';
import '../../../service_locator.dart';
import '../../cubits/surah_mini_player_cubit.dart';
import '../../utils/listening.dart';
import '../reading_goals/reading_goal_form_widgets.dart';
import 'settings_menu_item.dart';
import 'settings_sheet.dart';

/// How much room the audio heard without being downloaded may take.
class KeptAudioSettingsItem extends StatefulWidget {
  const KeptAudioSettingsItem({super.key});

  static bool get isAvailable => locator.isRegistered<AudioCacheRepository>();

  @override
  State<KeptAudioSettingsItem> createState() => _KeptAudioSettingsItemState();
}

class _KeptAudioSettingsItemState extends State<KeptAudioSettingsItem> {
  final AudioCacheRepository _cache = locator<AudioCacheRepository>();
  int? _usedBytes;

  @override
  void initState() {
    super.initState();
    unawaited(_measure());
  }

  Future<void> _measure() async {
    final bytes = await _cache.usedBytes();
    if (mounted) setState(() => _usedBytes = bytes);
  }

  Future<void> _open() async {
    final localizations = AppLocalizations.of(context)!;
    await showSettingsSheet<void>(
      context: context,
      title: localizations.keptAudioSetting,
      subtitle: localizations.keptAudioDescription,
      builder: (_) => _KeptAudioSheet(cache: _cache),
    );
    await _measure();
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final limit = _sizeOf(localizations, _cache.limitMegabytes);
    return SettingsMenuItem(
      icon: Icons.sd_storage_outlined,
      title: localizations.keptAudioSetting,
      subtitle: localizations.keptAudioSettingSubtitle,
      value: switch (_usedBytes) {
        null => limit,
        final bytes => localizations.keptAudioUsed(
          localizations.megabytesShort(megabytesOf(bytes)),
          limit,
        ),
      },
      onTap: _open,
    );
  }
}

String _sizeOf(AppLocalizations localizations, int megabytes) =>
    megabytes < 1000
    ? localizations.megabytesShort(megabytes)
    : localizations.gigabytesShort(megabytes ~/ 1000);

class _KeptAudioSheet extends StatefulWidget {
  const _KeptAudioSheet({required this.cache});

  final AudioCacheRepository cache;

  @override
  State<_KeptAudioSheet> createState() => _KeptAudioSheetState();
}

class _KeptAudioSheetState extends State<_KeptAudioSheet> {
  int? _usedBytes;
  bool _isWorking = false;
  bool _isCleared = false;

  @override
  void initState() {
    super.initState();
    unawaited(_run(() async {}));
  }

  Future<void> _run(Future<void> Function() work) async {
    setState(() => _isWorking = true);
    // Taken before the wait: the sheet may be closed meanwhile.
    final player = context.read<SurahMiniPlayerCubit?>();
    try {
      await work();
      final bytes = await widget.cache.usedBytes();
      if (mounted) setState(() => _usedBytes = bytes);
      // Some surahs may no longer follow one another.
      if (player?.state.reciterId case final reciterId?) {
        await player!.refreshQueueForReciter(reciterId);
      }
    } finally {
      if (mounted) setState(() => _isWorking = false);
    }
  }

  Future<void> _clear() async {
    await _run(widget.cache.clear);
    if (mounted) setState(() => _isCleared = true);
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final bytes = _usedBytes ?? 0;
    final isLeft = _isCleared && bytes > 0;
    return SettingsSheetCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FormSectionLabel(localizations.keptAudioLimit),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final megabytes in AudioCacheRepository.limits)
                QuickChoiceChip(
                  label: _sizeOf(localizations, megabytes),
                  selected: widget.cache.limitMegabytes == megabytes,
                  onTap: () {
                    if (_isWorking) return;
                    unawaited(
                      _run(() => widget.cache.setLimitMegabytes(megabytes)),
                    );
                  },
                ),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _isWorking || bytes == 0 || isLeft ? null : _clear,
            icon: const Icon(Icons.cleaning_services_outlined, size: 20),
            label: Text(
              bytes == 0
                  ? localizations.keptAudioEmpty
                  : localizations.keptAudioClear(
                      localizations.megabytesShort(megabytesOf(bytes)),
                    ),
            ),
          ),
          if (isLeft) ...[
            const SizedBox(height: 8),
            Text(
              localizations.keptAudioInUse,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: colorScheme.onSurface.withValues(alpha: 0.65),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
