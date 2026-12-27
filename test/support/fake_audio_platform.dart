import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers just_audio like a phone would: every file loads at once and lasts
/// ten seconds. Nothing is heard and the position does not move by itself.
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
  static const _ready = 3;

  final _messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// The files of each load, and the one it starts with.
  final loads = <({List<String> files, int index})>[];
  bool playing = false;
  String? _id;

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
          loads.add((
            files: _filesOf(arguments['audioSource'] as Map),
            index: index,
          ));
          await goTo(index);
          return {'duration': 10000000};
        case 'seek':
          await goTo((call.arguments as Map)['index'] as int? ?? 0);
        case 'play':
          playing = true;
        case 'pause':
          playing = false;
      }
      return <dynamic, dynamic>{};
    });
  }

  /// The player moves to the file [index].
  Future<void> goTo(int index) => _messenger.handlePlatformMessage(
    'com.ryanheise.just_audio.events.$_id',
    _codec.encodeSuccessEnvelope({
      'processingState': _ready,
      'updateTime': DateTime.now().millisecondsSinceEpoch,
      'updatePosition': 0,
      'bufferedPosition': 0,
      'duration': 10000000,
      'currentIndex': index,
    }),
    (_) {},
  );

  static List<String> _filesOf(Map<dynamic, dynamic> source) => [
    if (source['uri'] case final String uri) Uri.parse(uri).toFilePath(),
    for (final child in source['children'] as List? ?? const [])
      ..._filesOf(child as Map),
  ];
}
