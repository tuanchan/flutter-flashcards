Based on flutter_inappwebview_windows 0.6.0 from pub.dev. Upstream LICENSE retained.

Local fix: PermissionRequestCallback::decodeResult accepts null/non-map replies
and malformed permission responses by returning an empty optional. The existing
defaultBehaviour denies the request and completes the WebView2 deferral.

The Dart permission callback also denies resource kinds not represented by the
platform-interface enum, avoiding a null assertion in PermissionRequest.fromMap
when a newer WebView2 runtime introduces another permission kind.

Evidence: Windows crash dumps for flutterflashcard.exe (2026-12-03) resolve to
PermissionResponse's decode lambda, then std::get<flutter::EncodableMap> with a
null reply. The app's Dart permission handler alone did not eliminate the crash.

Referenced through the root pubspec.yaml dependency_overrides so the fix is
reproducible across machines without modifying the global Pub cache.
