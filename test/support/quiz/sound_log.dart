import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/quiz/quiz_sounds.dart';

/// What the quiz asks the phone to play, in order: `right`, `wrong`, `medal`,
/// `stop`.
List<String> logQuizSounds() {
  final log = <String>[];
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(QuizSounds.channel, (call) async {
    log.add(
      call.method == 'play'
          ? QuizSound.values.firstWhere((s) => s.asset == call.arguments).name
          : call.method,
    );
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(QuizSounds.channel, null),
  );
  return log;
}
