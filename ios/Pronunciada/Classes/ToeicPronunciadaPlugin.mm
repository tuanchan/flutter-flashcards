#import "ToeicPronunciadaPlugin.h"
#import "FlashCardsTextFrontend.h"

#include <atomic>
#include <cstring>
#include <memory>
#include <vector>
#include "pronunciada/csrc/pronunciation-scorer.h"

@implementation ToeicPronunciadaPlugin {
  std::unique_ptr<pronunciada::PronunciationScorer> _scorer;
  dispatch_queue_t _queue;
  std::atomic<uint64_t> _generation;
  NSString *_modelPath;
  NSString *_bundlePath;
  NSDictionary<NSString *, NSString *> *_bundles;
  NSString *_scorerLanguage;
}

+ (void)registerWithRegistrar:(NSObject<FlutterPluginRegistrar> *)registrar {
  ToeicPronunciadaPlugin *plugin = [[self alloc] init];
  plugin->_queue = dispatch_queue_create("toeic.pronunciada.cpu", DISPATCH_QUEUE_SERIAL);
  plugin->_generation.store(0);
  NSString *model = [registrar lookupKeyForAsset:@"assets/speech/model.q4.scoring.onnx"];
  NSString *bundle = [registrar lookupKeyForAsset:@"assets/speech/pronunciada-en.bin"];
  plugin->_modelPath = [[NSBundle mainBundle] pathForResource:model ofType:nil];
  plugin->_bundlePath = [[NSBundle mainBundle] pathForResource:bundle ofType:nil];
  NSMutableDictionary *bundles = [NSMutableDictionary dictionary];
  for (NSString *language in @[@"en", @"de", @"ja", @"zh", @"ko"]) {
    NSString *key = [registrar lookupKeyForAsset:[NSString stringWithFormat:@"assets/speech/pronunciada-%@.bin", language]];
    NSString *path = [[NSBundle mainBundle] pathForResource:key ofType:nil];
    if (path) bundles[language] = path;
  }
  plugin->_bundles = bundles;
  [[NSNotificationCenter defaultCenter] addObserver:plugin
      selector:@selector(releaseMemory:) name:UIApplicationDidReceiveMemoryWarningNotification object:nil];
  FlutterMethodChannel *channel = [FlutterMethodChannel methodChannelWithName:@"toeic/pronunciada"
                                                            binaryMessenger:[registrar messenger]];
  [registrar addMethodCallDelegate:plugin channel:channel];
}

- (void)releaseMemory:(NSNotification *)notification {
  // The serial queue keeps this from destroying a scorer during inference.
  dispatch_async(_queue, ^{ self->_scorer.reset(); });
}

- (void)handleMethodCall:(FlutterMethodCall *)call result:(FlutterResult)result {
  if ([call.method isEqualToString:@"status"]) {
    NSString *language = [call.arguments isKindOfClass:[NSDictionary class]] ? call.arguments[@"language"] : @"en";
    language = language ?: @"en";
    NSFileManager *files = NSFileManager.defaultManager;
    NSString *root = NSBundle.mainBundle.bundlePath;
    BOOL frontendReady = YES;
    if (![language isEqualToString:@"en"]) {
      for (NSString *asset in @[@"g2p/speech_text_frontend.py", @"g2p/pronunciada/data/zipa_tokens.txt",
                               @"python/lib/python3.13/encodings/__init__.py",
                               @"Frameworks/array.framework/array", @"Frameworks/unicodedata.framework/unicodedata"]) {
        frontendReady = frontendReady && [files fileExistsAtPath:[root stringByAppendingPathComponent:asset]];
      }
      if ([language isEqualToString:@"ja"]) {
        frontendReady = frontendReady && [files fileExistsAtPath:[root stringByAppendingPathComponent:@"openjtalk-dictionary/sys.dic"]];
      }
    }
    result(@{ @"available": @(_modelPath != nil && _bundles[language] != nil && frontendReady),
              @"languages": _bundles.allKeys,
              @"engine": @"Pronunciada 1.1.7 C++", @"offline": @YES });
    return;
  }
  if ([call.method isEqualToString:@"cancel"]) {
    _generation.fetch_add(1);
    result(nil);
    return;
  }
  if (![call.method isEqualToString:@"assess"]) {
    result(FlutterMethodNotImplemented);
    return;
  }
  NSDictionary *args = [call.arguments isKindOfClass:[NSDictionary class]] ? call.arguments : nil;
  FlutterStandardTypedData *typed = args[@"wav"];
  NSString *target = args[@"target"];
  NSString *language = args[@"language"] ?: @"en";
  NSString *reference = args[@"text"];
  NSString *bundlePath = _bundles[language];
  if (![typed isKindOfClass:[FlutterStandardTypedData class]] ||
      ![target isKindOfClass:[NSString class]] || target.length > 300000 ||
      typed.data.length < 3244 || typed.data.length > 960044 ||
      _modelPath == nil || bundlePath == nil ||
      (![language isEqualToString:@"en"] &&
       (![reference isKindOfClass:[NSString class]] || reference.length == 0 || reference.length > 1500))) {
    result([FlutterError errorWithCode:@"speech_input" message:@"Invalid recording or missing speech assets" details:nil]);
    return;
  }
  // Only normalized PCM from the repository is accepted. Re-check native input
  // before reading samples; no URLs, arbitrary file paths or network requests.
  NSData *audio = typed.data;
  const uint8_t *bytes = static_cast<const uint8_t *>(audio.bytes);
  auto u16 = [&](size_t i) { return uint16_t(bytes[i]) | (uint16_t(bytes[i + 1]) << 8); };
  auto u32 = [&](size_t i) { return uint32_t(u16(i)) | (uint32_t(u16(i + 2)) << 16); };
  if (memcmp(bytes, "RIFF", 4) || memcmp(bytes + 8, "WAVEfmt ", 8) ||
      memcmp(bytes + 36, "data", 4) || u32(16) != 16 || u16(20) != 1 ||
      u16(22) != 1 || u32(24) != 16000 || u16(34) != 16 ||
      u32(40) != audio.length - 44 || (audio.length - 44) % 2 != 0) {
    result([FlutterError errorWithCode:@"speech_format" message:@"Expected mono 16 kHz PCM WAV" details:nil]);
    return;
  }
  uint64_t generation = _generation.fetch_add(1) + 1;
  dispatch_async(_queue, ^{
    @autoreleasepool {
      NSString *output = nil;
      NSString *failure = nil;
      try {
        NSString *scoringTarget = target;
        if (![language isEqualToString:@"en"]) {
          NSError *error = nil;
          scoringTarget = FlashCardsPronunciationTarget(reference, language, &error);
          if (!scoringTarget) failure = @"text_frontend";
        }
        if (![self->_scorerLanguage isEqualToString:language]) {
          self->_scorer.reset();
          self->_scorerLanguage = language;
        }
        if (generation != self->_generation.load()) {
          failure = @"cancelled";
        } else if (failure == nil) {
          if (!self->_scorer) {
            pronunciada::PronunciationScorerConfig config;
            config.model = self->_modelPath.UTF8String;
            config.bundle = bundlePath.UTF8String;
            config.num_threads = 2;
            config.provider = "cpu";
            config.prosody = true;
            config.delivery = true;
            self->_scorer = pronunciada::PronunciationScorer::Create(config);
          }
          if (!self->_scorer) {
            failure = @"engine";
          } else if (generation == self->_generation.load()) {
            const uint8_t *pcm = static_cast<const uint8_t *>(audio.bytes) + 44;
            size_t count = (audio.length - 44) / 2;
            std::vector<float> samples(count);
            for (size_t i = 0; i < count; ++i) {
              int16_t sample = static_cast<int16_t>(uint16_t(pcm[2 * i]) | (uint16_t(pcm[2 * i + 1]) << 8));
              samples[i] = static_cast<float>(sample) / 32768.0f;
            }
            auto scored = self->_scorer->Score(samples.data(), static_cast<int32_t>(count),
                                               16000, std::string(scoringTarget.UTF8String), 0.5f);
            if (!scored.error.empty()) failure = @"score";
            else output = [NSString stringWithUTF8String:scored.ToJson().c_str()];
          }
        }
      } catch (const std::exception &) {
        failure = @"engine";
        self->_scorer.reset();
      }
      dispatch_async(dispatch_get_main_queue(), ^{
        if (generation != self->_generation.load()) {
          result([FlutterError errorWithCode:@"speech_cancelled" message:@"Scoring cancelled" details:nil]);
        } else if (failure != nil || output == nil) {
          NSString *code = [failure isEqualToString:@"text_frontend"] ? @"speech_text_frontend" : @"speech_engine";
          result([FlutterError errorWithCode:code message:@"On-device scoring could not finish" details:nil]);
        } else {
          result(output);
        }
      });
    }
  });
}
@end
