package com.example.flutterflashcard

/** C++ scoring and Open JTalk; all calls run on the channel's serial worker. */
object NativeSpeech {
    init { System.loadLibrary("flashcards_speech") }
    @JvmStatic external fun assess(model: String, bundle: String, language: String,
                                   target: String, wav: ByteArray): String
    @JvmStatic external fun setDictionary(path: String)
    @JvmStatic external fun frontend(text: String): String
    @JvmStatic external fun release()
}
