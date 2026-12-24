import AVFoundation
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    do {
      try AVAudioSession.sharedInstance().setCategory(
        .playback,
        mode: .default,
        options: [.allowAirPlay, .allowBluetoothA2DP]
      )
      try AVAudioSession.sharedInstance().setActive(true)
    } catch {
      NSLog("Failed to configure AVAudioSession for background playback: \(error)")
    }
    // Reading reminders: let flutter_local_notifications present
    // notifications while the app is in the foreground.
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self as UNUserNotificationCenterDelegate
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // UIScene lifecycle (mandatory from iOS 27 for apps built with its SDK):
  // the engine is created with the scene, so plugins register here instead
  // of in didFinishLaunching.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "BackupExclusions") {
      BackupExclusions.register(with: registrar.messenger())
    }
  }
}

/// Keeps out of the iCloud backup the folders the app can download or build
/// again (`BackupExclusions` in Dart gives them).
enum BackupExclusions {
  static func register(with messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(
      name: "com.saliouseck.wolofquran/backup", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "exclude", let paths = call.arguments as? [String] else {
        result(FlutterMethodNotImplemented)
        return
      }
      var excluded = 0
      for path in paths {
        var url = URL(fileURLWithPath: path, isDirectory: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        do {
          try url.setResourceValues(values)
          excluded += 1
        } catch {
          NSLog("Not excluded from the backup: \(path) — \(error)")
        }
      }
      result(excluded)
    }
  }
}
