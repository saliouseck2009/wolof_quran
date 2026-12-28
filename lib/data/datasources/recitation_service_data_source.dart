import 'dart:async';
import 'dart:convert';
import 'dart:developer' show log;
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/recitation_answer.dart';

/// Asks our server what changed at Quran Foundation, and keeps its last answer
/// about each voice: see `docs/quiz/PROPOSITION-SERVEUR-CLOUDFLARE.md`. Sends
/// nothing about the person.
class RecitationServiceDataSource {
  RecitationServiceDataSource({
    required Dio dio,
    required SharedPreferences prefs,
    String? Function()? remoteUrl,
    DateTime Function() now = DateTime.now,
    this.patience = const Duration(seconds: 10),
  }) : _dio = dio,
       _prefs = prefs,
       _remoteUrl = remoteUrl,
       _now = now;

  static const String _defineName = 'RECITATION_SERVICE_URL';

  /// Another server for a trial build, with
  /// `--dart-define=RECITATION_SERVICE_URL=…`.
  static const String _url = String.fromEnvironment(
    _defineName,
    defaultValue:
        'https://coran-wolof-audio.coran-wolof.workers.dev/v1/recitations',
  );

  static const String _statesKey = 'recitation_states_v1';
  static const String _answeredKey = 'recitation_service_answered_at';
  static const String _failedKey = 'recitation_service_failed_at';

  static const Duration _between = Duration(hours: 24);
  static const Duration _afterFailure = Duration(hours: 1);

  final Dio _dio;
  final SharedPreferences _prefs;

  /// The address of the remote config, when it gives one.
  final String? Function()? _remoteUrl;
  final DateTime Function() _now;

  /// The longest wait for an answer.
  final Duration patience;

  final StreamController<void> _removals = StreamController.broadcast();
  late Map<String, RecitationState> _states = _read();
  Future<bool>? _asking;

  /// The last thing said of a voice, null when nothing ever was.
  RecitationState? stateOf(String reciterId) => _states[reciterId];

  bool isRemoved(String reciterId) => stateOf(reciterId)?.isRemoved ?? false;

  /// Emits when a voice is taken away, or comes back.
  Stream<void> get removals => _removals.stream;

  /// Whether the server is to be asked again.
  bool get isDue =>
      !_isRecent(_answeredKey, _between) &&
      !_isRecent(_failedKey, _afterFailure);

  /// A date to come tells that the clock was put back: it is not recent.
  bool _isRecent(String key, Duration limit) {
    final time = _prefs.getInt(key);
    if (time == null) return false;
    final age = _now().difference(DateTime.fromMillisecondsSinceEpoch(time));
    return !age.isNegative && age < limit;
  }

  /// Returns whether a right answer came. Never fails.
  Future<bool> ask() => _asking ??= _ask().whenComplete(() => _asking = null);

  Future<bool> _ask() async {
    final cancelToken = CancelToken();
    final tooLong = Timer(patience, cancelToken.cancel);
    try {
      final response = await _dio.get<String>(
        const bool.hasEnvironment(_defineName)
            ? _url
            : _remoteUrl?.call() ?? _url,
        cancelToken: cancelToken,
        options: Options(responseType: ResponseType.plain),
      );
      if (response.statusCode != HttpStatus.ok) {
        throw HttpException('Status ${response.statusCode}');
      }
      final received = recitationsFromAnswer(
        jsonDecode(response.data ?? ''),
        now: _now(),
      );
      final former = _removed;
      // A voice that is not in the answer keeps what was said of it.
      _states = {..._states, ...received};
      await _prefs.setString(
        _statesKey,
        jsonEncode({
          for (final MapEntry(:key, :value) in _states.entries)
            key: value.toJson(),
        }),
      );
      await _prefs.setInt(_answeredKey, _now().millisecondsSinceEpoch);
      await _prefs.remove(_failedKey);
      final removed = _removed;
      if (removed.length != former.length || !removed.containsAll(former)) {
        _removals.add(null);
      }
      return true;
    } catch (e) {
      log('No answer about the recitations: $e');
      await _prefs.setInt(_failedKey, _now().millisecondsSinceEpoch);
      return false;
    } finally {
      tooLong.cancel();
    }
  }

  Set<String> get _removed => {
    for (final MapEntry(:key, :value) in _states.entries)
      if (value.isRemoved) key,
  };

  /// Whether the site of the recitations answers, whatever it says: the phone
  /// then has internet.
  Future<bool> isReachable(String verseUrl) async {
    final cancelToken = CancelToken();
    final tooLong = Timer(patience ~/ 2, cancelToken.cancel);
    try {
      await _dio.head<void>(
        verseUrl,
        cancelToken: cancelToken,
        options: Options(validateStatus: (_) => true),
      );
      return true;
    } on DioException {
      return false;
    } finally {
      tooLong.cancel();
    }
  }

  Map<String, RecitationState> _read() {
    try {
      final json = jsonDecode(_prefs.getString(_statesKey) ?? '{}') as Map;
      return {
        for (final MapEntry(:key, :value) in json.entries)
          if (RecitationState.fromJson(value) case final state?)
            key as String: state,
      };
    } on FormatException {
      return {};
    } on TypeError {
      return {};
    }
  }
}
