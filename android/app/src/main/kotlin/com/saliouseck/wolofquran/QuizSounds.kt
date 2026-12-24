package com.saliouseck.wolofquran

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import io.flutter.FlutterInjector
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.IOException

/**
 * The short sounds of the quiz (`QuizSounds` in Dart).
 *
 * A [SoundPool] never asks for the audio focus, so the players of the
 * recitation are left alone. It follows the media volume, that the keys of the
 * phone change during a game; nothing plays when the phone is on silent or on
 * vibrate.
 */
class QuizSounds(private val context: Context) {
    /** Created by the first sound: most users keep them off. */
    private val pool: SoundPool by lazy {
        SoundPool.Builder()
            .setMaxStreams(MAX_STREAMS)
            .setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build(),
            )
            .build()
            .apply {
                setOnLoadCompleteListener { _, id, status ->
                    if (status == 0) ready += id
                    if (id == waiting) {
                        waiting = null
                        if (status == 0) start(id)
                    }
                }
            }
    }
    private val sounds = mutableMapOf<String, Int>()
    private val ready = mutableSetOf<Int>()

    /** Plays as soon as it is loaded. */
    private var waiting: Int? = null
    private val streams = ArrayDeque<Int>()

    fun register(messenger: BinaryMessenger) {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "play" -> try {
                    play(call.arguments as String)
                    result.success(null)
                } catch (error: IOException) {
                    result.error("asset", error.message, null)
                }
                "stop" -> {
                    stop()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun play(asset: String) {
        val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        if (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL) return
        val id = sounds.getOrPut(asset) {
            val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)
            context.assets.openFd(key).use { pool.load(it, 1) }
        }
        if (id in ready) start(id) else waiting = id
    }

    private fun start(id: Int) {
        val stream = pool.play(id, 1f, 1f, 1, 0, 1f)
        if (stream == 0) return
        streams.addLast(stream)
        if (streams.size > MAX_STREAMS) streams.removeFirst()
    }

    private fun stop() {
        waiting = null
        while (streams.isNotEmpty()) pool.stop(streams.removeFirst())
    }

    private companion object {
        const val CHANNEL = "com.saliouseck.wolofquran/sounds"
        const val MAX_STREAMS = 2
    }
}
