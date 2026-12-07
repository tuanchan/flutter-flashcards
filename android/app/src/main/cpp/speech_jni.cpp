#include <jni.h>
#include <cstdint>
#include <cstring>
#include <memory>
#include <stdexcept>
#include <string>
#include <vector>
#include "pronunciada/csrc/pronunciation-scorer.h"
#include "mecab.h"
#include "njd.h"
#include "jpcommon.h"
#include "text2mecab.h"
#include "mecab2njd.h"
#include "njd2jpcommon.h"
#include "njd_set_pronunciation.h"
#include "njd_set_digit.h"
#include "njd_set_accent_phrase.h"
#include "njd_set_accent_type.h"
#include "njd_set_unvoiced_vowel.h"
#include "njd_set_long_vowel.h"

namespace {
// Owned by the Kotlin serial worker, never accessed from the main thread.
std::unique_ptr<pronunciada::PronunciationScorer> scorer;
std::string scorerLanguage, dictionary;
Mecab mecab;
NJD njd;
JPCommon common;
bool jtReady = false;

std::string utf8(JNIEnv *env, jstring value) {
  auto cls = env->FindClass("java/lang/String");
  auto method = env->GetMethodID(cls, "getBytes", "(Ljava/lang/String;)[B");
  auto charset = env->NewStringUTF("UTF-8");
  auto bytes = static_cast<jbyteArray>(env->CallObjectMethod(value, method, charset));
  std::string out(env->GetArrayLength(bytes), '\0');
  env->GetByteArrayRegion(bytes, 0, out.size(), reinterpret_cast<jbyte *>(out.data()));
  env->DeleteLocalRef(bytes); env->DeleteLocalRef(charset); env->DeleteLocalRef(cls);
  return out;
}
jstring javaString(JNIEnv *env, const std::string &text) {
  auto bytes = env->NewByteArray(text.size());
  env->SetByteArrayRegion(bytes, 0, text.size(), reinterpret_cast<const jbyte *>(text.data()));
  auto cls = env->FindClass("java/lang/String");
  auto ctor = env->GetMethodID(cls, "<init>", "([BLjava/lang/String;)V");
  auto charset = env->NewStringUTF("UTF-8");
  auto out = static_cast<jstring>(env->NewObject(cls, ctor, bytes, charset));
  env->DeleteLocalRef(bytes); env->DeleteLocalRef(charset); env->DeleteLocalRef(cls);
  return out;
}
void fail(JNIEnv *env) {
  // Do not expose audio, reference text or native internals in Android logs.
  env->ThrowNew(env->FindClass("java/lang/IllegalStateException"), "Native speech operation failed");
}
std::string quote(const char *value) {
  std::string out = "\"";
  for (const unsigned char c : std::string(value ? value : "")) {
    if (c == '"' || c == '\\') { out += '\\'; out += c; }
    else if (c < 32) {
      const char *hex = "0123456789abcdef";
      out += "\\u00"; out += hex[c >> 4]; out += hex[c & 15];
    } else out += c;
  }
  return out + "\"";
}
}

extern "C" JNIEXPORT jstring JNICALL
Java_com_example_flutterflashcard_NativeSpeech_assess(JNIEnv *env, jclass, jstring model,
    jstring bundle, jstring language, jstring target, jbyteArray input) {
  try {
    const auto size = env->GetArrayLength(input);
    if (size < 3244 || size > 960044) throw std::runtime_error("wav");
    std::vector<uint8_t> wav(size);
    env->GetByteArrayRegion(input, 0, size, reinterpret_cast<jbyte *>(wav.data()));
    auto u16 = [&](int i) { return uint16_t(wav[i]) | (uint16_t(wav[i+1]) << 8); };
    auto u32 = [&](int i) { return uint32_t(u16(i)) | (uint32_t(u16(i+2)) << 16); };
    if (memcmp(wav.data(), "RIFF", 4) || memcmp(wav.data()+8, "WAVEfmt ", 8) ||
        memcmp(wav.data()+36, "data", 4) || u32(16) != 16 || u16(20) != 1 ||
        u16(22) != 1 || u32(24) != 16000 || u16(34) != 16 ||
        u32(40) != size-44 || (size-44)%2) throw std::runtime_error("format");
    const auto lang = utf8(env, language);
    if (!scorer || scorerLanguage != lang) {
      scorer.reset();
      pronunciada::PronunciationScorerConfig config;
      config.model = utf8(env, model); config.bundle = utf8(env, bundle);
      config.num_threads = 2; config.provider = "cpu";
      config.prosody = true; config.delivery = true;
      scorer = pronunciada::PronunciationScorer::Create(config);
      scorerLanguage = lang;
    }
    if (!scorer) throw std::runtime_error("model");
    std::vector<float> samples((size-44)/2);
    for (size_t i=0; i<samples.size(); ++i)
      samples[i] = static_cast<int16_t>(u16(44+2*i))/32768.0f;
    auto result = scorer->Score(samples.data(), samples.size(), 16000, utf8(env, target), 0.5f);
    if (!result.error.empty()) throw std::runtime_error("score");
    return javaString(env, result.ToJson());
  } catch (const std::exception &) { scorer.reset(); fail(env); return nullptr; }
}

extern "C" JNIEXPORT void JNICALL
Java_com_example_flutterflashcard_NativeSpeech_setDictionary(JNIEnv *env, jclass, jstring path) {
  dictionary = utf8(env, path);
}

extern "C" JNIEXPORT jstring JNICALL
Java_com_example_flutterflashcard_NativeSpeech_frontend(JNIEnv *env, jclass, jstring input) {
  try {
    if (!jtReady) {
      Mecab_initialize(&mecab); NJD_initialize(&njd); JPCommon_initialize(&common);
      if (!Mecab_load(&mecab, dictionary.c_str())) throw std::runtime_error("dictionary");
      jtReady = true;
    }
    Mecab_refresh(&mecab); NJD_refresh(&njd); JPCommon_refresh(&common);
    const auto text = utf8(env, input);
    std::vector<char> normalized(65536);
    if (text.size() > 6000 || text2mecab(normalized.data(), normalized.size(), text.c_str()) !=
        TEXT2MECAB_RESULT_SUCCESS || !Mecab_analysis(&mecab, normalized.data()))
      throw std::runtime_error("reference");
    mecab2njd(&njd, Mecab_get_feature(&mecab), Mecab_get_size(&mecab));
    njd_set_pronunciation(&njd); njd_set_digit(&njd); njd_set_accent_phrase(&njd);
    njd_set_accent_type(&njd); njd_set_unvoiced_vowel(&njd); njd_set_long_vowel(&njd);
    std::string out = "{\"words\":[";
    bool first = true;
    for (auto *node = njd.head; node; node = node->next) {
      if (!first) out += ',';
      first = false;
      out += "{\"string\":" + quote(NJDNode_get_string(node)) +
        ",\"pron\":" + quote(NJDNode_get_pron(node)) + ",\"read\":" + quote(NJDNode_get_read(node)) +
        ",\"pos\":" + quote(NJDNode_get_pos(node)) + ",\"mora_size\":" +
        std::to_string(NJDNode_get_mora_size(node)) + "}";
    }
    njd2jpcommon(&common, &njd); JPCommon_make_label(&common);
    out += "],\"labels\":[";
    const auto count = JPCommon_get_label_size(&common);
    auto labels = JPCommon_get_label_feature(&common);
    for (int i=0; i<count; ++i) { if (i) out += ','; out += quote(labels[i]); }
    out += "]}";
    return javaString(env, out);
  } catch (const std::exception &) { fail(env); return nullptr; }
}

extern "C" JNIEXPORT void JNICALL
Java_com_example_flutterflashcard_NativeSpeech_release(JNIEnv *, jclass) {
  scorer.reset(); scorerLanguage.clear();
  if (jtReady) { Mecab_clear(&mecab); NJD_clear(&njd); JPCommon_clear(&common); jtReady = false; }
}
