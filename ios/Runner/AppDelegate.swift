import AVFoundation
import AudioToolbox
import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // The category only: activating the session here would stop the music of
    // another app when this one opens. just_audio activates it to play.
    do {
      try AVAudioSession.sharedInstance().setCategory(
        .playback,
        mode: .default,
        options: [.allowAirPlay, .allowBluetoothA2DP]
      )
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
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "QuizSounds") {
      QuizSounds.register(with: registrar)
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

/// The short sounds of the quiz (`QuizSounds` in Dart), as system sounds:
/// they follow the silent switch and leave the audio session, which belongs
/// to the recitation, as it is.
enum QuizSounds {
  private static var loaded: [String: SystemSoundID] = [:]

  static func register(with registrar: FlutterPluginRegistrar) {
    let channel = FlutterMethodChannel(
      name: "com.saliouseck.wolofquran/sounds", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "play":
        guard let asset = call.arguments as? String,
          let sound = sound(at: registrar.lookupKey(forAsset: asset))
        else {
          result(FlutterError(code: "asset", message: "\(call.arguments ?? "")", details: nil))
          return
        }
        AudioServicesPlaySystemSound(sound)
        result(nil)
      case "stop":
        // The only way to stop a system sound; the next one loads it again.
        loaded.values.forEach { AudioServicesDisposeSystemSoundID($0) }
        loaded.removeAll()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func sound(at key: String) -> SystemSoundID? {
    if let sound = loaded[key] { return sound }
    guard let path = Bundle.main.path(forResource: key, ofType: nil) else { return nil }
    var sound: SystemSoundID = 0
    let status = AudioServicesCreateSystemSoundID(URL(fileURLWithPath: path) as CFURL, &sound)
    guard status == kAudioServicesNoError else { return nil }
    loaded[key] = sound
    return sound
  }
}
