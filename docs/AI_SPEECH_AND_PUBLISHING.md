# AI, reading practice and releases

Settings has mutually exclusive ChatGPT/Gemini selectors. Gemini keeps its API
key and model; ChatGPT uses the OAuth/PKCE account flow copied from
`fluttertoeictraining`, with tokens in secure storage, a server-provided model
list and Responses requests. Text actions and their icons follow the selected
provider. Both settings providers use the same button component. AI surfaces
derive contrasting text/icon colors from the containing screen, including older
screens with a fixed black background.

Image learning keeps Gemini's detection plus local annotation renderer. ChatGPT
detects vocabulary, then invokes the Responses image-generation tool to create
an actual annotated photo poster: rounded charcoal labels, white arrows,
pronunciation, Vietnamese meanings in yellow, a vocabulary checklist and sparse
scrapbook decoration. Image generation requires a model/account with that tool;
an unavailable tool is reported instead of silently returning a locally drawn
image. The three supplied reference images define this visual brief; they are
not bundled into the app or uploaded automatically.

Reading practice uses the TOEIC popup, Cubit, microphone selection and real
Pronunciada scorer for English, German, Japanese, Mandarin and Korean. Both
Traditional (`zh-TW`/`zh-Hant`) and Simplified (`zh-CN`/`zh-Hans`) use Mandarin
phoneme/tone scoring; the card text is preserved. This is not Cantonese scoring.
Other languages retain the old speech-recognition popup.
Windows prefers its own `%LOCALAPPDATA%/FlashCardsSpeech` environment installed
by `setup_speech.bat`, with the former ToeicSpeech installation as a fallback.
The shared acoustic weights are prepared during setup, before recording.
iOS builds prepare the pinned model with
`python tool/prepare_pronunciada.py`, and link the vendored C++ scorer/ONNX
framework through CocoaPods. `tool/prepare_multilingual_speech.py` exports four
additional language bundles and embeds CPython 3.13 for the upstream German,
Chinese and Korean text rules, with the Chinese dictionaries included. Japanese
uses the native Open JTalk frontend and its bundled dictionary; optional
pyopenjtalk-plus neural reading corrections are not included on iOS, so rare
ambiguous readings may differ from Windows. Japanese pitch accent is not scored.
Python binary modules follow the framework packaging documented by CPython.
All computation stays on device; the existing C++ scorer performs inference.
Minimum iOS is 15.1. License notices are retained.
No speech recording is uploaded to GPT or Gemini. Model support alone does not
establish pronunciation accuracy on a particular device or learner.

On iPhone, TXT files placed in the app's Documents folder or its Inbox are
checked on resume and every three seconds while foregrounded. A file must be
stable, nonempty, at most 10 MB and UTF-8 or BOM-marked UTF-16. New/changed files
open the existing editable import page. Fingerprints are device-local; source
files are preserved. iOS does not allow watching arbitrary folders outside the
app's sandbox or running this scan continuously while suspended.

## Topic recovery and performance

Do not delete account topics by display name, even when empty: their children
may still be downloading. Remote orphan courses must not be given an invented
topic named after each course. Catalog cursor v5 replays once with explicit
ascending keyset order and applies incremental tombstones to recover child
rows missed under the older behavior, while keeping visible cache intact.

Home schema maintenance and bundled cleanup are coalesced per process. Realtime
reloads are debounced, and the topic grid uses a lazy sliver builder. Windows
launches in release mode by default; `runwindow.bat debug` enables hot reload.
These changes address identifiable repeated work; build success does not prove
a particular frame rate on every device.

## Telegram setup

1. Obtain your own API ID/API Hash at <https://my.telegram.org/apps> (API
   development tools; a desktop application).
2. Run `setup_telegram.bat`. Enter API details, phone, Telegram code and optional
   two-step password **in that terminal**. They are not requested in chat.
3. Setup starts a hidden watcher for
   `artifacts/ipa/flutterflashcard-unsigned.ipa`. Subsequent valid changed IPA
   files are sent automatically to conversation **777000**, as shown in the
   user's request, with `flutterflashcard-v1.ipa`, `v2`, etc.

`upload_ipa_telegram.bat` sends the current file immediately.
`upload_ipa_telegram.bat watch` starts/restarts the watcher after a Windows
restart. The watcher runs in the current Windows login session; no system-wide
startup task is installed. Close it through its PID in
`%LOCALAPPDATA%/FlashCardsPublisher/watch.pid` if needed.

Account session and API credentials are DPAPI-encrypted under
`%LOCALAPPDATA%/FlashCardsPublisher`, outside the repository and build artifacts.
The version ledger is committed locally only after a successful Telegram send;
recent tagged messages recover numbering if a local receipt was interrupted.
Repeated SHA-256 content is not uploaded twice. Logs in that directory do not
include credentials. Connecting Telegram has not happened until setup completes.

Sources: [Flutter performance](https://docs.flutter.dev/perf/best-practices),
[OpenAI image generation](https://developers.openai.com/api/docs/guides/tools-image-generation),
[Telegram API setup](https://core.telegram.org/api/obtaining_api_id),
[Telethon client](https://docs.telethon.dev/en/stable/modules/client.html).
