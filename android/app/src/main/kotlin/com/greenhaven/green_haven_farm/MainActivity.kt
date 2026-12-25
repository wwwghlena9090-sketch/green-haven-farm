package com.greenhaven.green_haven_farm

import android.content.res.AssetFileDescriptor
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.SoundPool
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "green_haven/audio"
    private var soundPool: SoundPool? = null
    private val soundIds = mutableMapOf<String, Int>()
    private var bgmPlayer: MediaPlayer? = null
    private var musicMuted = false
    private var sfxMuted = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initAudio()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "preloadSfx" -> {
                        val name = call.argument<String>("name")
                        if (name != null) loadSfx(name)
                        result.success(true)
                    }
                    "playSfx" -> {
                        val name = call.argument<String>("name")
                        val volume = (call.argument<Double>("volume") ?: 0.85).toFloat()
                        val rate = (call.argument<Double>("rate") ?: 1.0).toFloat()
                        if (!sfxMuted && name != null) {
                            playSfx(name, volume.coerceIn(0f, 1f), rate.coerceIn(0.6f, 1.5f))
                        }
                        result.success(true)
                    }
                    "startBgm" -> {
                        val assetPath = call.argument<String>("asset") ?: "assets/audio/bgm_farm_day.wav"
                        val volume = (call.argument<Double>("volume") ?: 0.42).toFloat()
                        startBgm(assetPath, volume)
                        result.success(true)
                    }
                    "setMusicMuted" -> {
                        musicMuted = call.argument<Boolean>("muted") ?: false
                        val v = if (musicMuted) 0f else 0.42f
                        bgmPlayer?.setVolume(v, v)
                        result.success(true)
                    }
                    "setSfxMuted" -> {
                        sfxMuted = call.argument<Boolean>("muted") ?: false
                        result.success(true)
                    }
                    "pauseBgm" -> {
                        try {
                            if (bgmPlayer?.isPlaying == true) bgmPlayer?.pause()
                        } catch (_: Exception) {}
                        result.success(true)
                    }
                    "resumeBgm" -> {
                        try {
                            if (!musicMuted && bgmPlayer != null && bgmPlayer?.isPlaying == false) {
                                bgmPlayer?.start()
                            }
                        } catch (_: Exception) {}
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun initAudio() {
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        soundPool = SoundPool.Builder()
            .setMaxStreams(10)
            .setAudioAttributes(attrs)
            .build()
    }

    private fun loadSfx(name: String) {
        if (soundIds.containsKey(name)) return
        val pool = soundPool ?: return
        try {
            val loader = FlutterInjector.instance().flutterLoader()
            val key = loader.getLookupKeyForAsset("assets/audio/$name.wav")
            val afd: AssetFileDescriptor = assets.openFd(key)
            val id = pool.load(afd, 1)
            soundIds[name] = id
            afd.close()
        } catch (_: Exception) {
            // Silently ignore missing assets so gameplay never crashes.
        }
    }

    private fun playSfx(name: String, volume: Float, rate: Float) {
        val pool = soundPool ?: return
        val id = soundIds[name]
        if (id != null && id != 0) {
            pool.play(id, volume, volume, 1, 0, rate)
        } else {
            loadSfx(name)
        }
    }

    private fun startBgm(assetPath: String, volume: Float) {
        try {
            if (bgmPlayer != null) {
                val v = if (musicMuted) 0f else volume
                bgmPlayer?.setVolume(v, v)
                if (bgmPlayer?.isPlaying == false) bgmPlayer?.start()
                return
            }
            val loader = FlutterInjector.instance().flutterLoader()
            val key = loader.getLookupKeyForAsset(assetPath)
            val afd = assets.openFd(key)
            val mp = MediaPlayer()
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_GAME)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )
            mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
            afd.close()
            mp.isLooping = true
            val v = if (musicMuted) 0f else volume
            mp.setVolume(v, v)
            mp.prepare()
            mp.start()
            bgmPlayer = mp
        } catch (_: Exception) {
            // Safe offline fallback.
        }
    }

    override fun onPause() {
        super.onPause()
        try {
            if (bgmPlayer?.isPlaying == true) bgmPlayer?.pause()
        } catch (_: Exception) {}
    }

    override fun onResume() {
        super.onResume()
        try {
            if (!musicMuted && bgmPlayer != null && bgmPlayer?.isPlaying == false) {
                bgmPlayer?.start()
            }
        } catch (_: Exception) {}
    }

    override fun onDestroy() {
        try {
            bgmPlayer?.release()
            bgmPlayer = null
            soundPool?.release()
            soundPool = null
        } catch (_: Exception) {}
        super.onDestroy()
    }
}
