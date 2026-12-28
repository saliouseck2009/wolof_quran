import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wolof_quran/core/services/audio_notification_channel.dart';

const _methods = MethodChannel('dexterous.com/flutter/local_notifications');

Map<String, Object?> _channel(String id, String name) => {
  'id': id,
  'name': name,
  'description': null,
  'groupId': null,
  'showBadge': false,
  // Silenced by the person in the settings of the phone.
  'importance': Importance.min.value,
  'bypassDnd': false,
  'playSound': false,
  'sound': null,
  'enableLights': false,
  'enableVibration': false,
  'vibrationPattern': null,
  'ledColor': 0,
  'audioAttributesUsage': AudioAttributesUsage.notification.value,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final android = AndroidFlutterLocalNotificationsPlugin();
  late List<MethodCall> written;

  void phoneWith(List<Map<String, Object?>> channels) {
    written = [];
    messenger.setMockMethodCallHandler(_methods, (call) async {
      if (call.method == 'getNotificationChannels') return channels;
      written.add(call);
      return null;
    });
  }

  tearDown(() => messenger.setMockMethodCallHandler(_methods, null));

  test('is named after the app in each language', () {
    expect(AudioNotificationChannel.nameIn('fr'), 'Coran Wolof Audio');
    expect(AudioNotificationChannel.nameIn('en'), 'Wolof Quran Audio');
    expect(AudioNotificationChannel.nameIn('ar'), 'القرآن الولوف');
  });

  // Another id would lose the settings of everybody who has the app.
  test('keeps the id of the version in the stores', () {
    expect(AudioNotificationChannel.id, 'com.saliouseck.wolofquran.audio');
  });

  test('a channel already there gets its new name and nothing else', () async {
    phoneWith([
      _channel('quiz_reminders', 'Quiz'),
      _channel(AudioNotificationChannel.id, 'Wolof Quran Audio'),
    ]);
    await AudioNotificationChannel.rename('fr', android: android);

    expect(written.single.method, 'createNotificationChannel');
    final sent = written.single.arguments as Map;
    expect(sent['id'], AudioNotificationChannel.id);
    expect(sent['name'], 'Coran Wolof Audio');
    expect(sent['importance'], Importance.min.value);
    expect(sent['showBadge'], isFalse);
    expect(sent['playSound'], isFalse);
    expect(sent['enableVibration'], isFalse);
  });

  test('nothing is written when the name is already right', () async {
    phoneWith([_channel(AudioNotificationChannel.id, 'Coran Wolof Audio')]);
    await AudioNotificationChannel.rename('fr', android: android);
    expect(written, isEmpty);
  });

  test('a channel not there yet is left to audio_service', () async {
    phoneWith([_channel('quiz_reminders', 'Quiz')]);
    await AudioNotificationChannel.rename('fr', android: android);
    expect(written, isEmpty);
  });

  test('a phone that refuses never disturbs the app', () async {
    messenger.setMockMethodCallHandler(
      _methods,
      (_) async => throw PlatformException(code: 'refused'),
    );
    await AudioNotificationChannel.rename('fr', android: android);
  });
}
