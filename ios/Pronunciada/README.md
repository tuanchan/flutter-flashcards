# Pronunciada mobile integration

The local CocoaPod compiles the real Pronunciada C++ scorer into Runner. The
Flutter channel `toeic/pronunciada` accepts only normalized mono 16 kHz PCM WAV
and a pronunciation target. It runs CPU inference on a serial background queue,
reuses the loaded scorer, suppresses cancelled results, and releases the model
on an iOS memory warning. Audio is never sent to a service.

Android compiles the same scorer through CMake/JNI and uses the same Flutter
channel and language bundles. Both mobile platforms support English, German,
Japanese, Mandarin (simplified and traditional input), and Korean. Android
supports arm64-v8a devices and x86_64 emulators, with Android API 24 or newer.

The acoustic model, alignment and scoring run in C++. The non-English text
frontends use the pinned upstream Python rules inside the app, not a Python
process or a server. Open JTalk's Japanese analysis is compiled natively on both
platforms. The text-only lexicon index uses standard-library arrays instead of
NumPy; no NumPy/ONNX Python wheels are required on the phone. iOS explicitly
sets the embedded interpreter's executable to Runner so Apple's framework
loader can resolve the bundled standard-library extensions.

Pinned sources:

- Pronunciada **1.1.7**, commit `8ede99219ebfb4bb0caa741a5752082a471431e1`.
- kaldi-native-fbank **1.23.3**, commit `24133e7a70326de71c07de2bee68c28e249d53be`.
- KissFFT commit `febd4caeed32e33ad8b2e0bb5ea77542c40f18ec`.
- CocoaPods `onnxruntime-c` **1.23.0**; this requires **iOS 15.1**.

`vendor/` contains the unmodified scorer and the necessary fbank/FFT sources.
Licenses and attribution are in `Licenses/` and the app's speech asset notice.

## Assets

Before a mobile build, run `python tool/prepare_pronunciada.py` with NumPy
installed, install `pyopenjtalk-plus==0.4.1.post10`, then run
`python tool/prepare_multilingual_speech.py`. On macOS this also packages the
iOS interpreter and compiles Open JTalk. For Android, additionally run
`python tool/prepare_android_speech.py`; Android embeds its interpreter through
Chaquopy. GitHub Actions performs these steps automatically. Preparation fetches the
pinned upstream source and verifies the acoustic model's original SHA-256,
exports the extra encoder outputs required for stress/delivery, and creates:

- `model.q4.scoring.onnx`: approximately 52 MB, same ZIPA backbone as the PC.
- `pronunciada-en.bin`: approximately 9 MB, English adapters/calibrators/heads.
- `pronunciada-{de,ja,zh,ko}.bin`: each language's adapters and scoring heads.
- `english-targets.json.gz`: approximately 1.2 MB, 136,078 interned word templates
  plus the English letter-to-sound table, vowel and onset rules.
- `manifest.json`: source revision, sizes and SHA-256 for the generated assets.

Model/data files are included in the IPA. There is no first-use model download,
Python process, Azure resource, or server on the iPhone. They are ignored by Git;
the source generator and notice are tracked.

## Text and output

The Dart data layer composes the selected passage from upstream English word
templates, applies upstream cross-word alternatives (flapping, optional dropped
sounds and weak forms), and uses the upstream letter-context table for unknown
English spellings. Unknown words are marked uncertain. Common numeric forms
are pre-generated; other number readings have a conservative fallback.

The native C++ core computes accuracy, fluency, completeness, prosody, word,
phoneme and stress scores. The repository maps the same 0–1 score fields to the
0–100 UI scale used by the PC's compatibility adapter. The UI displays heard
sounds, stress evidence and up to four simple suggestions from low sound/stress
scores; timestamps remain in the raw native result. The Python
`coaching()`/`tips()` system is not ported; do not describe the phone build as
100% identical to PC. Arbitrary abbreviations, rare names and unusual number
readings can differ in their text front-end.

No iPhone runtime or pronunciation parity claim follows from a successful
source analysis or build. No app/audio tests were run for this integration.
`tool/audit_ipa_speech.py` checks the IPA ZIP, asset hashes, language manifest,
text resources and Python extension references without running the app.

The original ONNX Runtime download host has a broken TLS certificate. The local
podspec uses the Fushi archived CocoaPods cache mirror, pinned by SHA-256
`ff03bf6fe0865b329a0c3efd3b5b30e381f54d2647682d4bca83c7c1d57356b3`.
CocoaPods verifies the archive hash; HTTPS verification remains enabled.
