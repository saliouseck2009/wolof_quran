package com.saliouseck.wolofquran

import android.os.Bundle
import androidx.core.view.WindowCompat
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : AudioServiceActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        WindowCompat.setDecorFitsSystemWindows(window, false)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        QuizHaptics(applicationContext).register(flutterEngine.dartExecutor.binaryMessenger)
        QuizSounds(applicationContext).register(flutterEngine.dartExecutor.binaryMessenger)
    }

    // Back on the first screen would finish the activity, and audio_service
    // then destroys the Flutter engine: reopening restarts Dart (warm start,
    // ~5x slower). Send the task to the background instead, like the Home key
    // and like Android 12+ does for launcher activities.
    override fun popSystemNavigator(): Boolean {
        if (!isTaskRoot) return false
        moveTaskToBack(true)
        return true
    }
}
