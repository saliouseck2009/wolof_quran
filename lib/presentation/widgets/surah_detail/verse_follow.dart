import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:quran/quran.dart' as quran;

import '../../cubits/surah_mini_player_cubit.dart';
import '../audio/player_parts.dart' as player_parts;

/// The verse of [surah] being listened to, and whether the page brings each
/// one on screen as it comes.
class VerseFollow extends ChangeNotifier {
  /// [isStopped]: the page opened on another verse than the one being heard,
  /// and stays there.
  VerseFollow({
    required this.surah,
    required SurahMiniPlayerCubit? player,
    bool isOn = false,
    bool isStopped = false,
    this.onHeardToEnd,
  }) : _isOn = isOn,
       _isStopped = isStopped {
    if (player == null) return;
    _read(player.state);
    var last = player.state;
    _sub = player.stream.listen((state) {
      final previous = last;
      last = state;
      final wasPlaying = _isPlaying;
      if (!_read(state)) return;
      if (_isOn && _isEndOf(previous, state)) onHeardToEnd?.call();
      if (_isPlaying && !wasPlaying) _onPlaybackStarted(previous);
      notifyListeners();
    });
  }

  /// Whether [surah] is being heard now, not just open in the player.
  static bool isPlayed(int surah, SurahMiniPlayerCubit? player) {
    final state = player?.state;
    return state?.surahNumber == surah && player_parts.isHeard(state!);
  }

  final int surah;

  /// Called when the last verse has been followed to its end, which stays
  /// under the screen when the verse is long.
  final VoidCallback? onHeardToEnd;

  StreamSubscription<SurahMiniPlayerState>? _sub;

  /// 0 for the introduction, null when this surah is not in the player.
  int? get heard => _heard;
  int? _heard;

  /// False too while a verse is awaited that does not come.
  bool get isPlaying => _isPlaying;
  bool _isPlaying = false;

  /// The player hides the lower part of the page, whatever it plays.
  bool get isPanelOpen => _isPanelOpen;
  bool _isPanelOpen = false;

  bool get isOn => _isOn;
  bool _isOn;

  /// Not to be turned on again by the player alone.
  bool _isStopped;

  /// The verse to bring on screen, null when there is none.
  int? get target => _isOn ? _heard : null;

  void start() {
    _isStopped = false;
    _set(true);
  }

  void stop() {
    if (!_isOn) return;
    _isStopped = true;
    _set(false);
  }

  void _set(bool isOn) {
    if (isOn == _isOn) return;
    _isOn = isOn;
    notifyListeners();
  }

  /// Someone who starts listening wants to see it, wherever they were.
  void _onPlaybackStarted(SurahMiniPlayerState previous) {
    if (!previous.hasActiveSurah) {
      _isStopped = false;
    } else if (previous.surahNumber != surah && !_isOn) {
      // The player came here by itself, from the surah before: the page does
      // not move under someone who reads.
      _isStopped = true;
    }
    _isOn = !_isStopped;
  }

  /// A player closed during the last verse leaves it unfinished: its position
  /// goes back to zero first.
  bool _isEndOf(SurahMiniPlayerState previous, SurahMiniPlayerState state) {
    if (previous.surahNumber != surah ||
        previous.verseNumber != quran.getVerseCount(surah) ||
        state.surahNumber == surah) {
      return false;
    }
    if (state.hasActiveSurah) return true;
    final duration = previous.duration;
    return previous.isSeekReady &&
        duration != null &&
        duration - previous.position < const Duration(seconds: 3);
  }

  /// The player says its position several times a second: false when nothing
  /// changed here.
  bool _read(SurahMiniPlayerState state) {
    final heard = state.surahNumber == surah ? state.verseNumber : null;
    final listening = state.listening;
    final isPlaying =
        heard != null &&
        player_parts.isHeard(state) &&
        !(listening != null && listening.isWaiting && listening.block != null);
    final isPanelOpen =
        state.hasActiveSurah &&
        (state.uiState == SurahMiniPlayerUiState.expanded ||
            // It comes back to the open panel.
            state.uiState == SurahMiniPlayerUiState.fullscreen);
    if (heard == _heard &&
        isPlaying == _isPlaying &&
        isPanelOpen == _isPanelOpen) {
      return false;
    }
    _heard = heard;
    _isPlaying = isPlaying;
    _isPanelOpen = isPanelOpen;
    return true;
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
