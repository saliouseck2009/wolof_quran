import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wolof_quran/data/datasources/recitation_keeper.dart';
import 'package:wolof_quran/data/repositories/quiz/quiz_settings_repository_impl.dart';

void main() {
  test('audio options: Wi-Fi follows the rules until chosen, reset', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final repository = QuizSettingsRepositoryImpl(preferences);

    var settings = await repository.settings();
    expect(settings.audioWifiOnly, isNull);
    expect(settings.wifiOnly(true), isTrue);
    expect(settings.wifiOnly(false), isFalse);
    expect(settings.keepListenedVerses, isFalse);
    // Another setting is saved: the app still has its question to ask.
    await repository.save(settings.copyWith(sounds: true));
    expect(preferences.getBool(RecitationKeeper.keepKey), isNull);

    await repository.save(
      settings.copyWith(
        audioWifiOnly: false,
        keepListenedVerses: true,
        downloadedJuz: {30, 2},
        offeredJuz: {28},
      ),
    );
    settings = await repository.settings();
    expect(settings.wifiOnly(true), isFalse);
    expect(settings.keepListenedVerses, isTrue);
    expect(settings.downloadedJuz, {2, 30});
    expect(settings.offeredJuz, {28});

    await repository.reset();
    settings = await repository.settings();
    expect(settings.audioWifiOnly, isNull);
    // The answer is for the whole app, not only for the quiz.
    expect(settings.keepListenedVerses, isTrue);
  });

  test('the sounds are off until chosen; the choice is kept', () async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await SharedPreferences.getInstance();
    final repository = QuizSettingsRepositoryImpl(preferences);
    final settings = await repository.settings();
    expect(settings.sounds, isFalse);

    await repository.save(settings.copyWith(sounds: true));
    expect(
      (await QuizSettingsRepositoryImpl(preferences).settings()).sounds,
      isTrue,
    );

    await repository.save(settings.copyWith(sounds: false));
    expect((await repository.settings()).sounds, isFalse);

    await repository.save(settings.copyWith(sounds: true));
    await repository.reset();
    expect((await repository.settings()).sounds, isFalse);
  });
}
