import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/quiz/quiz_haptics.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<String> native;
  late List<String> flutter;

  setUp(() {
    native = [];
    flutter = [];
    messenger.setMockMethodCallHandler(QuizHaptics.channel, (call) async {
      native.add(call.method);
      return null;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'HapticFeedback.vibrate') {
        flutter.add('${call.arguments}');
      }
      return null;
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    messenger.setMockMethodCallHandler(QuizHaptics.channel, null);
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
  });

  test('Android plays the vibrations of the app', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await QuizHaptics.light();
    await QuizHaptics.strong();
    expect(native, ['light', 'strong']);
    expect(flutter, isEmpty);
  });

  test('iOS keeps the haptics of Flutter', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await QuizHaptics.light();
    await QuizHaptics.strong();
    expect(native, isEmpty);
    expect(flutter, [
      'HapticFeedbackType.lightImpact',
      'HapticFeedbackType.heavyImpact',
    ]);
  });

  test('Android without the channel falls back on Flutter', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    messenger.setMockMethodCallHandler(QuizHaptics.channel, null);
    await QuizHaptics.light();
    expect(flutter, ['HapticFeedbackType.lightImpact']);
  });
}
