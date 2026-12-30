import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Android only keeps the shape of a notification's small icon: the launcher
/// icon, which has a background, shows as a plain square.
void main() {
  const res = 'android/app/src/main/res';

  test('the notifications use the icon without a background', () {
    expect(File('$res/drawable/ic_notification.xml').existsSync(), isTrue);
    expect(
      File('lib/service_locator.dart').readAsStringSync(),
      contains("androidNotificationIcon: 'drawable/ic_notification'"),
    );
    expect(
      File('lib/core/services/app_notifications.dart').readAsStringSync(),
      contains("AndroidInitializationSettings('@drawable/ic_notification')"),
    );
  });

  test('the release build keeps the icon, only named in Dart', () {
    final keep = File(
      '$res/raw/com_saliouseck_wolofquran_keep.xml',
    ).readAsStringSync();
    expect(keep, contains('@drawable/ic_notification'));
  });
}
