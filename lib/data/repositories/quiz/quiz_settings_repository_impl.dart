import 'package:shared_preferences/shared_preferences.dart';

import '../../../domain/entities/quiz/quiz_settings.dart';
import '../../../domain/repositories/quiz/quiz_settings_repository.dart';
import '../../datasources/recitation_keeper.dart';

/// The quiz settings in the shared preferences, under `quiz_…` keys.
class QuizSettingsRepositoryImpl implements QuizSettingsRepository {
  static const _reminderEnabled = 'quiz_reminder_enabled';
  static const _reminderMoment = 'quiz_reminder_moment';
  static const _reminderMinutes = 'quiz_reminder_minutes';
  static const _reminderOffered = 'quiz_reminder_offered';
  static const _vibrations = 'quiz_vibrations';
  static const _sounds = 'quiz_sounds';
  static const _helps = 'quiz_helps';
  static const _medalsSeen = 'quiz_medals_seen';
  static const _audioWifiOnly = 'quiz_audio_wifi_only';

  /// The answer given for the whole app: see `KeptRecitationsRepository`. It
  /// is not the quiz's own, which [reset] would forget.
  static const _keepListened = RecitationKeeper.keepKey;
  static const _downloadedJuz = 'quiz_audio_downloaded_juz';
  static const _offeredJuz = 'quiz_audio_offered_juz';
  static const _challengeTimer = 'quiz_challenge_timer';
  static const _duelNames = 'quiz_duel_names';

  static const _keys = [
    _reminderEnabled,
    _reminderMoment,
    _reminderMinutes,
    _reminderOffered,
    _vibrations,
    _sounds,
    _helps,
    _medalsSeen,
    _audioWifiOnly,
    _downloadedJuz,
    _offeredJuz,
    _challengeTimer,
    _duelNames,
  ];

  final SharedPreferences _prefs;

  QuizSettingsRepositoryImpl(this._prefs);

  @override
  Future<QuizSettings> settings() async {
    const defaults = QuizSettings();
    return QuizSettings(
      reminderEnabled: _prefs.getBool(_reminderEnabled) ?? false,
      reminderMoment: ReminderMoment.fromId(_prefs.getString(_reminderMoment)),
      reminderMinutes: _prefs.getInt(_reminderMinutes),
      reminderOffered: _prefs.getBool(_reminderOffered) ?? false,
      vibrations: _prefs.getBool(_vibrations) ?? defaults.vibrations,
      sounds: _prefs.getBool(_sounds) ?? defaults.sounds,
      helps: _prefs.getBool(_helps) ?? defaults.helps,
      medalsSeen: (_prefs.getStringList(_medalsSeen) ?? const []).toSet(),
      audioWifiOnly: _prefs.getBool(_audioWifiOnly),
      keepListenedVerses:
          _prefs.getBool(_keepListened) ?? defaults.keepListenedVerses,
      downloadedJuz: _numbers(_downloadedJuz),
      offeredJuz: _numbers(_offeredJuz),
      challengeTimer: _prefs.getBool(_challengeTimer),
      duelNames: switch (_prefs.getStringList(_duelNames)) {
        [final one, final two] => (one, two),
        _ => defaults.duelNames,
      },
    );
  }

  Set<int> _numbers(String key) => {
    for (final value in _prefs.getStringList(key) ?? const <String>[])
      ?int.tryParse(value),
  };

  Future<void> _saveNumbers(String key, Set<int> numbers) =>
      _prefs.setStringList(key, [
        for (final number in numbers.toList()..sort()) '$number',
      ]);

  @override
  Future<void> save(QuizSettings settings) async {
    const defaults = QuizSettings();
    await _prefs.setBool(_reminderEnabled, settings.reminderEnabled);
    await _prefs.setString(_reminderMoment, settings.reminderMoment.id);
    if (settings.reminderMinutes case final minutes?) {
      await _prefs.setInt(_reminderMinutes, minutes);
    } else {
      await _prefs.remove(_reminderMinutes);
    }
    await _prefs.setBool(_reminderOffered, settings.reminderOffered);
    await _prefs.setBool(_vibrations, settings.vibrations);
    await _prefs.setBool(_sounds, settings.sounds);
    await _prefs.setBool(_helps, settings.helps);
    await _prefs.setStringList(
      _medalsSeen,
      settings.medalsSeen.toList()..sort(),
    );
    final wifiOnly = settings.audioWifiOnly;
    if (wifiOnly != null) await _prefs.setBool(_audioWifiOnly, wifiOnly);
    // No answer stays no answer: the app then asks.
    if ((_prefs.getBool(_keepListened) ?? defaults.keepListenedVerses) !=
        settings.keepListenedVerses) {
      await _prefs.setBool(_keepListened, settings.keepListenedVerses);
    }
    await _saveNumbers(_downloadedJuz, settings.downloadedJuz);
    await _saveNumbers(_offeredJuz, settings.offeredJuz);
    final timer = settings.challengeTimer;
    if (timer != null) await _prefs.setBool(_challengeTimer, timer);
    final (one, two) = settings.duelNames;
    await _prefs.setStringList(_duelNames, [one, two]);
  }

  @override
  Future<void> reset() async {
    for (final key in _keys) {
      await _prefs.remove(key);
    }
  }
}
