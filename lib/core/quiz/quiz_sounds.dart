import 'dart:developer';

import 'package:flutter/services.dart';

/// The short sounds of the quiz: drops of water, made by
/// `docs/quiz/sons/make_sounds.py`.
enum QuizSound {
  right,
  wrong,

  /// Follows the coin of `MedalCoin`: a drop at each turn, one at the stop.
  medal;

  String get asset => 'assets/sounds/quiz/$name.wav';
}

/// Plays them (« Sons » of the quiz settings, off until the user asks for
/// them).
///
/// The app plays them natively (`QuizSounds.kt`, `AppDelegate.swift`), apart
/// from the players of the recitation: no audio focus is taken, no audio
/// session changes, and a phone on silent stays silent.
class QuizSounds {
  static const channel = MethodChannel('com.saliouseck.wolofquran/sounds');

  /// A recitation or a tafsir is heard: nothing plays over it.
  final bool Function() isReciting;

  const QuizSounds({required this.isReciting});

  Future<void> play(QuizSound sound) async {
    if (isReciting()) return;
    await _call('play', sound.asset);
  }

  /// Stops what is left of a sound (the page of a medal closes).
  Future<void> stop() => _call('stop');

  /// A sound that fails never disturbs a game.
  Future<void> _call(String method, [String? asset]) async {
    try {
      await channel.invokeMethod<void>(method, asset);
    } on MissingPluginException {
      log('No quiz sounds on this platform');
    } on PlatformException catch (error) {
      log('Quiz sound failed', error: error);
    }
  }
}
