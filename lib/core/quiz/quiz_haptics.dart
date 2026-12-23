import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The two vibrations of the quiz answers.
///
/// On Android, Flutter's [HapticFeedback] asks for predefined effects, which
/// entry-level phones (Galaxy A16…) silently ignore. The app plays them itself
/// there, with a plain vibration when the effect is missing
/// (`QuizHaptics.kt`).
abstract final class QuizHaptics {
  @visibleForTesting
  static const channel = MethodChannel('com.saliouseck.wolofquran/haptics');

  /// A right answer.
  static Future<void> light() => _play('light', HapticFeedback.lightImpact);

  /// A mistake.
  static Future<void> strong() => _play('strong', HapticFeedback.heavyImpact);

  static Future<void> _play(
    String effect,
    Future<void> Function() fallback,
  ) async {
    if (defaultTargetPlatform != TargetPlatform.android) return fallback();
    try {
      await channel.invokeMethod<void>(effect);
    } on MissingPluginException {
      await fallback();
    } on PlatformException {
      await fallback();
    }
  }
}
