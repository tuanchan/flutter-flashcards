package com.example.flutterflashcard

import android.content.Context
import android.os.Handler
import android.os.Looper
import com.chaquo.python.Python
import com.chaquo.python.android.AndroidPlatform
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicLong

class PronunciationChannel(private val context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "toeic/pronunciada")
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val generation = AtomicLong()
    private val languages = setOf("en", "de", "ja", "zh", "ko")
    private val root = File(context.noBackupFilesDir, "pronunciada-v1.1.7")
    private var prepared = false

    init { channel.setMethodCallHandler(::handle) }

    private fun copyAsset(asset: String, destination: File) {
        val children = context.assets.list(asset) ?: emptyArray()
        if (children.isNotEmpty()) {
            children.forEach { copyAsset("$asset/$it", File(destination, it)) }
        } else {
            destination.parentFile!!.mkdirs()
            context.assets.open(asset).use { input ->
                val temp = File(destination.path + ".tmp")
                temp.outputStream().use { input.copyTo(it) }
                check(temp.renameTo(destination)) { "speech_assets" }
            }
        }
    }

    private fun prepare() {
        if (prepared) return
        // Replace on first use after each process start, so an app update never
        // reuses a stale bundle. The model remains mapped/reused for this session.
        copyAsset("flutter_assets/assets/speech/model.q4.scoring.onnx", File(root, "model.onnx"))
        languages.forEach {
            copyAsset("flutter_assets/assets/speech/pronunciada-$it.bin", File(root, "$it.bin"))
        }
        copyAsset("openjtalk-dictionary", File(root, "dictionary"))
        NativeSpeech.setDictionary(File(root, "dictionary").path)
        if (!Python.isStarted()) Python.start(AndroidPlatform(context))
        prepared = true
    }

    private fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "cancel" -> { generation.incrementAndGet(); result.success(null) }
            "status" -> {
                val language = call.argument<String>("language") ?: "en"
                worker.execute {
                    val available = language in languages && runCatching {
                        context.assets.open("flutter_assets/assets/speech/model.q4.scoring.onnx").close()
                        context.assets.open("flutter_assets/assets/speech/pronunciada-$language.bin").close()
                        if (language == "ja") check(context.assets.list("openjtalk-dictionary")?.isNotEmpty() == true)
                    }.isSuccess
                    main.post { result.success(mapOf("available" to available, "languages" to languages.toList(), "offline" to true)) }
                }
            }
            "assess" -> {
                val language = call.argument<String>("language") ?: "en"
                val wav = call.argument<ByteArray>("wav")
                val text = call.argument<String>("text") ?: ""
                val target = call.argument<String>("target") ?: ""
                if (language !in languages || wav == null || wav.size !in 3244..960044 ||
                    text.isBlank() || text.length > 1500 || target.length > 300000) {
                    result.error("speech_input", "Invalid recording or reference", null)
                    return
                }
                val current = generation.incrementAndGet()
                worker.execute {
                    var stage = "speech_assets"
                    try {
                        prepare()
                        stage = "speech_text_frontend"
                        val reference = if (language == "en") target else
                            Python.getInstance().getModule("speech_text_frontend")
                                .callAttr("target", text, language).toString()
                        check(reference.isNotBlank())
                        stage = "speech_engine"
                        check(current == generation.get())
                        val output = NativeSpeech.assess(File(root, "model.onnx").path,
                            File(root, "$language.bin").path, language, reference, wav)
                        main.post {
                            if (current == generation.get()) result.success(output)
                            else result.error("speech_cancelled", "Scoring cancelled", null)
                        }
                    } catch (_: Exception) {
                        main.post {
                            val code = if (current != generation.get()) "speech_cancelled" else stage
                            result.error(code, "On-device pronunciation could not finish", null)
                        }
                    } catch (_: LinkageError) {
                        main.post { result.error("speech_assets", "Native speech library unavailable", null) }
                    }
                }
            }
            else -> result.notImplemented()
        }
    }

    fun close() {
        generation.incrementAndGet()
        channel.setMethodCallHandler(null)
        worker.execute { runCatching { NativeSpeech.release() } }
        worker.shutdown()
    }
}
