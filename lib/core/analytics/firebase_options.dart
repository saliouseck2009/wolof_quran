import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Identifiers of the Firebase project `coran-wolof-app`. They only name
/// the project and ship inside every build: they are not secrets.
class AppFirebaseOptions {
  const AppFirebaseOptions._();

  /// Null where the app has no Firebase app (desktop, tests).
  static FirebaseOptions? get currentPlatform {
    if (kIsWeb) return null;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => _android,
      TargetPlatform.iOS => _ios,
      _ => null,
    };
  }

  static const FirebaseOptions _android = FirebaseOptions(
    apiKey: 'AIzaSyBoNefFUhJR1W8Pkld4D8Q5NqvHfA-dFUU',
    appId: '1:941281126306:android:caad1413f93dcb0bd834fb',
    messagingSenderId: '941281126306',
    projectId: 'coran-wolof-app',
    storageBucket: 'coran-wolof-app.firebasestorage.app',
  );

  static const FirebaseOptions _ios = FirebaseOptions(
    apiKey: 'AIzaSyAKrZVLllj4uwEOM7BROGBawqdgjed7uF8',
    appId: '1:941281126306:ios:116b9dae4d4595a6d834fb',
    messagingSenderId: '941281126306',
    projectId: 'coran-wolof-app',
    storageBucket: 'coran-wolof-app.firebasestorage.app',
    iosBundleId: 'com.saliouseck.wolofquran',
  );
}
