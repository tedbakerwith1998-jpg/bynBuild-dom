package com.domino.domino

import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private var pool: SoundPool? = null
    private val ids = HashMap<String, Int>()
    private val ready = HashSet<Int>()
    private val names = listOf("place", "draw", "win", "lose", "block")

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        val p = SoundPool.Builder().setMaxStreams(4).setAudioAttributes(attrs).build()
        p.setOnLoadCompleteListener { _, id, status -> if (status == 0) ready.add(id) }
        pool = p
        for (name in names) {
            try {
                val file = File(cacheDir, "$name.wav")
                assets.open("flutter_assets/assets/sfx/$name.wav").use { input ->
                    file.outputStream().use { out -> input.copyTo(out) }
                }
                ids[name] = p.load(file.absolutePath, 1)
            } catch (e: Exception) {
                // a missing sound only means silence for that effect
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "domino/sfx")
            .setMethodCallHandler { call, result ->
                if (call.method == "play") {
                    val id = ids[call.arguments as? String ?: ""]
                    if (id != null && ready.contains(id)) {
                        pool?.play(id, 1f, 1f, 1, 0, 1f)
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun onDestroy() {
        pool?.release()
        pool = null
        super.onDestroy()
    }
}
