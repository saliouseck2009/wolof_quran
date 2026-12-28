import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers just_audio like a phone would: every file loads at once. Nothing is heard and the position does not move by itself.
class FakeAudioPlatform {
  FakeAudioPlatform() {
    _handle('com.ryanheise.just_audio.methods', (call) async {
      if (call.method == 'init') {
        _connect((call.arguments as Map)['id'] as String);
      }
      return <dynamic, dynamic>{};
    });
  }

  static const _codec = StandardMethodCodec();
  static const _idle = 0;
  static const _ready = 3;
  static const _completed = 4;

  final _messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// The files of each load, and the one it starts with.
  final loads = <({List<String> files, int index})>[];
  bool playing = false;

  /// What the player holds now, and where it stands.
  final files = <String>[];
  int index = 0;
  bool ended = false;

  /// Android goes to the next file by itself when one is added after the end.
  /// An iPhone waits to be told.
  bool advancesAfterEnd = true;

  /// Where a file is when the phone tells about it.
  Duration startsAt = Duration.zero;

  /// How long a file lasts, ten seconds unless told otherwise.
  Duration Function(String file) lasts = _tenSeconds;
  static Duration _tenSeconds(String file) => const Duration(seconds: 10);
  int get _duration => lasts(heard).inMicroseconds;

  /// Holds back the answer to a load or an addition.
  Future<void> Function()? slow;
  String? _id;

  String get heard => files[index];

  void _handle(String channel, Future<Object?> Function(MethodCall) handler) =>
      _messenger.setMockMethodCallHandler(MethodChannel(channel), handler);

  void _connect(String id) {
    _id = id;
    for (final name in ['events', 'data']) {
      _handle('com.ryanheise.just_audio.$name.$id', (_) async => null);
    }
    _handle('com.ryanheise.just_audio.methods.$id', (call) async {
      switch (call.method) {
        case 'load':
          final arguments = call.arguments as Map;
          final index = arguments['initialIndex'] as int? ?? 0;
          files
            ..clear()
            ..addAll(_filesOf(arguments['audioSource'] as Map));
          loads.add((files: [...files], index: index));
          await slow?.call();
          await goTo(index);
          return {'duration': _duration};
        case 'concatenatingInsertAll':
          final added = (call.arguments as Map)['children'] as List;
          for (final child in added) {
            files.addAll(_filesOf(child as Map));
          }
          await slow?.call();
          if (ended && advancesAfterEnd) {
            await goTo(playing ? index + 1 : index);
          }
        case 'seek':
          await goTo((call.arguments as Map)['index'] as int? ?? index);
        case 'play':
          playing = true;
        case 'pause':
          playing = false;
      }
      return <dynamic, dynamic>{};
    });
  }

  /// The player moves to the file [index].
  Future<void> goTo(int index) {
    this.index = index;
    ended = false;
    return _tell(_ready);
  }

  /// The current file is heard to its end.
  Future<void> finish() {
    if (index + 1 < files.length) return goTo(index + 1);
    ended = true;
    return _tell(_completed);
  }

  /// The current file cannot be read.
  Future<void> fail() => _tell(_idle, errorCode: 0);

  Future<void> _tell(int state, {int? errorCode}) =>
      _messenger.handlePlatformMessage(
        'com.ryanheise.just_audio.events.$_id',
        _codec.encodeSuccessEnvelope({
          'processingState': state,
          'updateTime': DateTime.now().millisecondsSinceEpoch,
          'updatePosition': state == _completed
              ? _duration
              : startsAt.inMicroseconds,
          'bufferedPosition': 0,
          'duration': _duration,
          'currentIndex': index,
          'errorCode': ?errorCode,
        }),
        (_) {},
      );

  static List<String> _filesOf(Map<dynamic, dynamic> source) => [
    if (source['uri'] case final String uri) Uri.parse(uri).toFilePath(),
    for (final child in source['children'] as List? ?? const [])
      ..._filesOf(child as Map),
  ];
}
