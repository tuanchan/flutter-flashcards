part of flutterflashcard_main;

/// Uses the visible website UI, never account tokens or private endpoints.
/// Kept mounted while hidden so a foreground photo job can finish rendering.
class WebImageStudio extends StatefulWidget {
  const WebImageStudio({super.key});
  @override
  State<WebImageStudio> createState() => _WebImageStudioState();
}

class _WebImageStudioState extends State<WebImageStudio> {
  static bool _diagnosticsRegistered = false;
  static _WebImageStudioState? _debugActive;
  void _registerDiagnostics() {
    if (!kDebugMode) return;
    _debugActive = this;
    if (_diagnosticsRegistered) return;
    _diagnosticsRegistered = true;
    developer.registerExtension('ext.flashcards.imageWeb.inspect', (
      method,
      params,
    ) async {
      final state = _debugActive;
      if (state == null || !state.mounted) {
        return developer.ServiceExtensionResponse.result('{"ready":false}');
      }
      return state._inspectWebsite();
    });
  }

  Future<developer.ServiceExtensionResponse> _inspectWebsite() async {
    final controller = _controllers[_gpt];
    if (controller == null)
      return developer.ServiceExtensionResponse.result('{"ready":false}');
    final evaluated = await controller.evaluateJavascript(
      source: r'''
JSON.stringify({host:location.hostname,ready:document.readyState,
phase:window.__fcImageJob?.phase,
expectedFiles:window.__fcImageJob?.expectedFiles,
editor:!!document.querySelector('#prompt-textarea,rich-textarea [contenteditable="true"],textarea')})
''',
    );
    return developer.ServiceExtensionResponse.result(
      jsonEncode({'ready': true, 'page': evaluated}),
    );
  }

  final _controllers = <bool, webview.InAppWebViewController>{};
  final _opened = <bool>{};
  bool _visible = false, _gpt = true, _busy = false;
  bool _signingOut = false;
  String _notice = 'Đăng nhập website trước khi tạo ảnh.';
  int _job = 0;
  String _activePrompt = '';
  String? _manualResponse;
  bool _pastingResponse = false;

  Future<void> _pasteResponse() async {
    if (_pastingResponse || !_busy) return;
    _pastingResponse = true;
    final job = _job;
    final input = TextEditingController();
    String? error;
    try {
      final result = await showDialog<String>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, update) => AlertDialog(
            title: const Text('Nhập câu trả lời từ AI'),
            content: SizedBox(
              width: 480,
              child: TextField(
                controller: input,
                minLines: 4,
                maxLines: 10,
                decoration: InputDecoration(
                  hintText: 'Dán JSON đã chép từ chatbox',
                  errorText: error,
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Hủy'),
              ),
              TextButton(
                onPressed: () async {
                  final clipboard = await Clipboard.getData(
                    Clipboard.kTextPlain,
                  );
                  if (dialogContext.mounted) input.text = clipboard?.text ?? '';
                },
                child: const Text('Dán'),
              ),
              TextButton(
                onPressed: () {
                  final raw = input.text.trim();
                  final first = raw.indexOf('{'), last = raw.lastIndexOf('}');
                  try {
                    if (first < 0 || last <= first)
                      throw const FormatException();
                    final json = raw.substring(first, last + 1);
                    if (jsonDecode(json) is! Map) throw const FormatException();
                    Navigator.pop(dialogContext, json);
                  } catch (_) {
                    update(
                      () => error = 'Hãy dán đầy đủ JSON mà prompt yêu cầu.',
                    );
                  }
                },
                child: const Text('Nhận vào app'),
              ),
            ],
          ),
        ),
      );
      if (mounted && job == _job && _busy && result != null) {
        _manualResponse = result;
      }
    } finally {
      // Wait for the dialog's closing transition before releasing its input.
      await Future<void>.delayed(const Duration(milliseconds: 300));
      input.dispose();
      _pastingResponse = false;
    }
  }

  void _cancelJob() {
    final controller = _controllers[_gpt];
    if (controller != null)
      unawaited(
        controller
            .evaluateJavascript(
              source:
                  'if(window.__fcImageJob) window.__fcImageJob.cancelled = true;',
            )
            .catchError((_) => null),
      );
    setState(() {
      _job++;
      _busy = false;
    });
  }

  void warmUp(bool gpt) {
    if (!mounted || _opened.contains(gpt)) return;
    setState(() => _opened.add(gpt));
  }

  Future<bool> hasSignedInSession(bool gpt) async {
    if (_signingOut) return false;
    warmUp(gpt);
    final deadline = DateTime.now().add(const Duration(seconds: 10));
    while (mounted && DateTime.now().isBefore(deadline)) {
      final controller = _controllers[gpt];
      if (controller != null) {
        try {
          final result = await controller.evaluateJavascript(
            source: gpt
                ? r'''
(() => {
  if (location.hostname !== 'chatgpt.com') return false;
  return !!document.querySelector('[data-testid="accounts-profile-button"], [data-testid="profile-button"], button[aria-label="Open profile menu"]');
})()
'''
                : r'''
(() => {
  if (location.hostname !== 'gemini.google.com') return false;
  const account = document.querySelector('a[href*="accounts.google.com/SignOutOptions"], a[aria-label*="Google Account"], a[aria-label*="Tài khoản Google"]');
  const composer = document.querySelector('rich-textarea [contenteditable="true"], .ql-editor[contenteditable="true"], textarea');
  const login = [...document.querySelectorAll('a,button')].some(e =>
    /^(sign in|đăng nhập)$/i.test((e.innerText || '').trim()) && e.getBoundingClientRect().width > 0);
  return !!composer && (!!account || !login);
})()
''',
          );
          if (result == true || result == 'true') {
            if (mounted)
              setState(
                () => _notice =
                    'Chatbox đã sẵn sàng. Ẩn trang để trở lại màn chụp.',
              );
            return true;
          }
        } catch (_) {
          /* The sign-in page may still be loading. */
        }
      }
      await Future<void>.delayed(const Duration(milliseconds: 350));
    }
    return false;
  }

  void show(bool gpt) => setState(() {
    if (!_busy && !_signingOut) _gpt = gpt;
    _opened.add(_gpt);
    _visible = true;
  });

  Future<void> _signOut() async {
    if (_signingOut) return;
    final provider = _gpt;
    final controller = _controllers[provider];
    setState(() {
      _job++;
      _busy = false;
      _signingOut = true;
      _notice = 'Đang đăng xuất…';
    });
    try {
      final currentUrl = await controller?.getUrl();
      if (controller != null) {
        await controller.stopLoading();
        await controller.evaluateJavascript(
          source:
              'delete window.__fcImageJob; localStorage.clear(); sessionStorage.clear();',
        );
      }
      if (!mounted) return;
      setState(() {
        _opened.remove(provider);
        _controllers.remove(provider);
      });
      await WidgetsBinding.instance.endOfFrame;
      final manager = webview.CookieManager.instance();
      final hosts = <String>{
        if (provider) ...[
          'chatgpt.com',
          'auth.openai.com',
          'auth0.openai.com',
          'openai.com',
        ] else ...[
          'gemini.google.com',
          'accounts.google.com',
          'google.com',
        ],
        // Also reset an unfinished Google sign-in shown inside this WebView.
        if (currentUrl?.host == 'accounts.google.com') ...[
          'accounts.google.com',
          'google.com',
        ],
      };
      for (final host in hosts) {
        for (final domain in [host, '.$host']) {
          await manager.deleteCookies(
            url: webview.WebUri('https://$host/'),
            domain: domain,
          );
        }
      }
      if (!mounted) return;
      setState(() {
        _opened.add(provider);
        _notice = 'Đã xóa phiên web. Bạn có thể đăng nhập tài khoản khác.';
      });
    } catch (_) {
      if (mounted)
        setState(() {
          _opened.add(provider);
          _notice = 'Chưa đăng xuất hoàn tất. Hãy thử lại.';
        });
    } finally {
      if (mounted) setState(() => _signingOut = false);
    }
  }

  Future<Uint8List> _png(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes);
    try {
      final frame = await codec.getNextFrame();
      try {
        final data = await frame.image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        if (data == null) throw const FormatException('Không đọc được ảnh.');
        return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
      } finally {
        frame.image.dispose();
      }
    } finally {
      codec.dispose();
    }
  }

  Future<Uint8List> generate({
    required bool gpt,
    Uint8List? source,
    required String language,
    required List<Map<String, String>> vocabulary,
    ValueChanged<String>? onStatus,
    String? analysisPrompt,
    bool showWebsite = false,
  }) async {
    if (_busy || _signingOut)
      throw const FormatException('Trang AI đang xử lý. Hãy thử lại sau.');
    final job = ++_job;
    final timer = Stopwatch()..start();
    String? lastProgress;
    final marker = 'FC_IMAGE_${DateTime.now().microsecondsSinceEpoch}_$job';
    _manualResponse = null;
    _activePrompt = analysisPrompt == null
        ? ''
        : '$analysisPrompt\nRequest reference: $marker. Return only the requested JSON, do not include this reference.';
    setState(() {
      _busy = true;
      _gpt = gpt;
      _opened.add(gpt);
      _visible = showWebsite;
      _notice =
          'App sẽ tự gửi ${source == null ? 'yêu cầu' : 'ảnh'} và nhận kết quả. '
          'Đăng nhập nếu cần; có thể chép prompt và dán JSON vào app.';
    });
    try {
      final bytes = source == null ? null : await _png(source);
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final referencePaths =
          manifest
              .listAssets()
              .where(
                (path) =>
                    path.startsWith('assets/image_learning_references/') &&
                    RegExp(
                      r'\.(png|jpe?g|webp)$',
                      caseSensitive: false,
                    ).hasMatch(path),
              )
              .toList()
            ..sort();
      final references = <String>[];
      for (final path in referencePaths.take(analysisPrompt == null ? 3 : 0)) {
        final data = await rootBundle.load(path);
        references.add(
          base64Encode(
            await _png(
              data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
            ),
          ),
        );
      }
      final deadline = DateTime.now().add(const Duration(minutes: 8));
      var initialized = false;
      var submitted = false;
      var warned = false;
      DateTime? actionSince;
      while (mounted && job == _job && DateTime.now().isBefore(deadline)) {
        if (_pastingResponse) {
          await Future<void>.delayed(const Duration(milliseconds: 250));
          continue;
        }
        if (_manualResponse != null && analysisPrompt != null) {
          setState(() => _visible = false);
          return Uint8List.fromList(utf8.encode(_manualResponse!));
        }
        final controller = _controllers[gpt];
        if (controller != null) {
          try {
            if (!initialized) {
              final installed = await controller.evaluateJavascript(
                source:
                    '''
(() => {
if (!['chatgpt.com', 'gemini.google.com'].includes(location.hostname)) return false;
window.__fcImageJob = ${jsonEncode({'marker': marker, 'textOnly': analysisPrompt != null, 'image': bytes == null ? null : base64Encode(bytes), 'references': references, 'prompt': analysisPrompt != null ? _activePrompt : '''Create an actual vertical vocabulary PHOTO POSTER using the attached photo.
${references.isEmpty ? '' : 'The FIRST attachment (flashcards-photo.png) is the source photo to transform. All remaining attachments (style-reference-N.png) are STYLE REFERENCES ONLY. Closely match their scrapbook composition, charcoal labels, white hand-drawn arrows, typography hierarchy, yellow Vietnamese translations and restrained decorative details. Do not copy their objects, vocabulary, logos or watermarks. Use only the source photo and the vocabulary below for content.'}
Preserve the real scene and recognizable objects. Give EACH recognized object in
the vocabulary list a clean, continuous opaque white sticker outline that follows
its visible silhouette, with a narrow white backing just outside the object edge
(about 4-6 pixels at 1024px image width). Keep object details and the original
background visible. Outline the objects themselves, not only their labels. Do not
use rectangular bounding boxes or large white panels behind the objects.
Add charcoal rounded labels with
white outlines and curved white arrows pointing to each object, white $language
terms and pronunciation, warm yellow Vietnamese meanings. Cute scrapbook style,
sparse pastel hearts and stars, a compact vocabulary checklist. Use exactly:
${jsonEncode(vocabulary)}
Do not return code, SVG or instructions: generate the final image.
Request reference: $marker (do not draw this reference on the image).''', 'phase': submitted ? 'sent' : 'prepare'})};
return true;
})()
''',
              );
              initialized = installed == true;
            }
            final evaluated = await controller
                .callAsyncJavaScript(
                  functionBody: 'return await $_webImageStep;',
                )
                .timeout(const Duration(seconds: 30));
            final result = evaluated?.value;
            if (!mounted || job != _job) break;
            // Do not complete a route while its paste dialog is still open.
            if (_pastingResponse) continue;
            final map = result is Map
                ? result
                : result is String
                ? jsonDecode(result)
                : null;
            if (map is Map && map['marker'] == marker) {
              final progress = '${map['phase']}/${map['status']}';
              if (progress != lastProgress) {
                lastProgress = progress;
                debugPrint(
                  'WEB_IMAGE_PROGRESS provider=${gpt ? 'gpt' : 'gemini'} elapsed_ms=${timer.elapsedMilliseconds} phase=$progress',
                );
                onStatus?.call(
                  map['status'] == 'action'
                      ? 'Trang AI cần thao tác. Nhấn Trang AI để kiểm tra đăng nhập, ảnh đính kèm và nút Gửi.'
                      : map['status'] == 'download'
                      ? 'Website chặn tải ảnh. Nhấn Trang AI để xem kết quả.'
                      : map['phase'] == 'sent'
                      ? analysisPrompt != null
                            ? 'Đã gửi ảnh. Đang chờ chatbox nhận diện từ vựng...'
                            : 'Đã gửi. Đang chờ chatbox tạo ảnh đẹp, sẽ lâu hơn...'
                      : 'Đang chuẩn bị và tải ảnh lên chatbox...',
                );
              }
              if (map['phase'] == 'sent') submitted = true;
              if (map['status'] == 'download' && map['data'] is String) {
                final uri = Uri.tryParse(map['data'] as String);
                if (uri != null &&
                    uri.scheme == 'https' &&
                    (uri.host.endsWith('.googleusercontent.com') ||
                        uri.host.endsWith('.oaiusercontent.com') ||
                        uri.host == 'chatgpt.com')) {
                  try {
                    final response = await webImageHttp
                        .get(uri)
                        .timeout(const Duration(seconds: 45));
                    if (response.statusCode == 200 &&
                        (response.headers['content-type'] ?? '').startsWith(
                          'image/',
                        ) &&
                        response.bodyBytes.length <= 20000000) {
                      final image = response.bodyBytes;
                      await _png(image); // Validate downloaded image bytes.
                      return image;
                    }
                  } catch (_) {
                    /* Keep the visible website download fallback. */
                  }
                }
              }
              if (analysisPrompt != null &&
                  map['status'] == 'text' &&
                  map['data'] is String) {
                setState(() => _visible = false);
                return Uint8List.fromList(utf8.encode(map['data'] as String));
              }
              if (map['status'] == 'image' && map['data'] is String) {
                final data = map['data'] as String;
                if (data.length > 28000000) {
                  throw const FormatException(
                    'Ảnh tạo ra quá lớn để lưu tự động.',
                  );
                }
                final image = await _png(base64Decode(data));
                if (!mounted || job != _job)
                  throw const FormatException('Đã hủy tạo ảnh.');
                setState(() => _visible = false);
                return image;
              }
              final manual = map['status'] == 'action';
              if (!manual) actionSince = null;
              if (manual) actionSince ??= DateTime.now();
              if (manual &&
                  !warned &&
                  DateTime.now().difference(actionSince!).inSeconds >= 12) {
                if (kDebugMode) {
                  final diagnostic = await controller.callAsyncJavaScript(
                    functionBody: r'''
return {phase:window.__fcImageJob?.phase,
inputs:[...document.querySelectorAll('input[type=file]')].map(e=>({accept:e.accept,n:e.files.length})),
imgs:[...document.images].map(e=>({w:e.naturalWidth,h:e.naturalHeight,blob:e.src.startsWith('blob:')})),
buttons:[...document.querySelectorAll('button')].map(e=>({test:e.getAttribute('data-testid'),label:e.getAttribute('aria-label'),disabled:e.disabled})).filter(e=>e.test || /upload|attach|send|file/i.test(e.label||''))};
''',
                  );
                  debugPrint('WEB_IMAGE_DIAG ${jsonEncode(diagnostic?.value)}');
                }
                warned = true;
                setState(() {
                  _visible = true;
                  _notice =
                      'Đăng nhập/xác minh nếu cần. Kiểm tra ảnh đính kèm và bấm Gửi nếu website yêu cầu.';
                });
                showAppToast(
                  context,
                  'Trang AI cần thao tác. Nhấn nút Trang AI để mở.',
                );
              }
              if (map['status'] == 'sent') {
                setState(
                  () => _notice =
                      'Đã gửi yêu cầu. App sẽ tự nhận kết quả khi AI trả lời xong.',
                );
              }
              if (map['status'] == 'download' && !warned) {
                warned = true;
                setState(() {
                  _visible = true;
                  _notice =
                      'Website chặn tải tự động. Hãy tải ảnh xuống rồi nhập lại vào app.';
                });
                showAppToast(
                  context,
                  'Website chặn tải ảnh. Nhấn Trang AI để xem.',
                );
              }
            } else if (map is Map && map['status'] == 'action') {
              onStatus?.call(
                'Cần đăng nhập website. Nhấn Trang AI để tiếp tục.',
              );
              // Navigation during sign-in replaces the JS context. Restore
              // the same job, preserving whether its request was already sent.
              initialized = false;
              if (!warned) {
                warned = true;
                setState(() {
                  _visible = true;
                  _notice =
                      'Đăng nhập website để tiếp tục. App sẽ tự chờ ảnh mới sau khi gửi.';
                });
                showAppToast(
                  context,
                  'Cần đăng nhập website. Nhấn Trang AI để mở.',
                );
              }
            }
          } on FormatException {
            rethrow;
          } catch (_) {
            // A login or full-page navigation clears the JavaScript context.
            // Do not resend automatically: the user may already have sent it.
            if (!warned) {
              warned = true;
              setState(() {
                _visible = true;
                _notice =
                    'Kiểm tra trang AI để đăng nhập hoặc tiếp tục yêu cầu.';
              });
              showAppToast(
                context,
                'Nhấn Trang AI để kiểm tra yêu cầu đang chờ.',
              );
            }
          }
        }
        await Future<void>.delayed(const Duration(seconds: 2));
      }
      throw FormatException(
        job != _job
            ? 'Đã hủy tạo ảnh trên website.'
            : 'Hết thời gian chờ ảnh. Bạn có thể mở trang AI để xem kết quả.',
      );
    } finally {
      if (mounted && job == _job) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _job++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Observe appearance changes for legacy explicit styles.
    _registerDiagnostics();
    final colors = AppUi.of(context);
    return Offstage(
      offstage: !_visible,
      child: AppMaterial(
        color: colors.panel,
        child: SafeArea(
          child: Column(
            children: [
              Row(
                children: [
                  const SizedBox(width: 12),
                  Expanded(
                    child: AppText(
                      '${_gpt ? 'ChatGPT' : 'Gemini'} Web',
                      style: TextStyle(
                        color: colors.text,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  if (_busy)
                    AppTextButton(
                      onPressed: _cancelJob,
                      child: const AppText('Dừng'),
                    ),
                  AppTextButton(
                    onPressed: _signingOut ? null : _signOut,
                    child: AppText(_signingOut ? 'Đang thoát…' : 'Đăng xuất'),
                  ),
                  StudipheIconButton(
                    liquidGlass: AppAppearance.liquidGlass,
                    tooltip: 'Ẩn trang AI',
                    onPressed: () => setState(() => _visible = false),
                    icon: AppIcon(
                      Icons.keyboard_arrow_down,
                      color: colors.text,
                    ),
                  ),
                ],
              ),
              if (_busy && _activePrompt.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Wrap(
                    spacing: 12,
                    children: [
                      AppTextButton(
                        onPressed: () async {
                          await Clipboard.setData(
                            ClipboardData(text: _activePrompt),
                          );
                          if (mounted) showAppToast(context, 'Đã chép prompt');
                        },
                        child: const AppText('Chép prompt'),
                      ),
                      AppTextButton(
                        onPressed: _pasteResponse,
                        child: const AppText('Dán câu trả lời'),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                child: AppText(
                  _notice,
                  style: TextStyle(color: colors.muted, fontSize: 12),
                ),
              ),
              if (_busy) const LinearProgressIndicator(),
              Expanded(
                child: Stack(
                  children: [
                    for (final provider in _opened)
                      Positioned.fill(
                        child: Offstage(
                          offstage: provider != _gpt,
                          child: webview.InAppWebView(
                            key: ValueKey(provider),
                            initialUrlRequest: webview.URLRequest(
                              url: webview.WebUri(
                                provider
                                    ? 'https://chatgpt.com/'
                                    : 'https://gemini.google.com/app',
                              ),
                            ),
                            initialSettings: webview.InAppWebViewSettings(
                              javaScriptEnabled: true,
                              incognito: false,
                              transparentBackground: false,
                              isInspectable: false,
                            ),
                            onWebViewCreated: (controller) =>
                                _controllers[provider] = controller,
                            // Windows 0.6.0 dereferences a null PermissionRequest result
                            // inside PermissionRequestCallback::decodeResult. Always reply
                            // with a map; let the browser prompt for trusted origins.
                            onPermissionRequest: (controller, request) async {
                              final origin = Uri.tryParse(
                                request.origin.toString(),
                              );
                              final trusted =
                                  origin?.scheme == 'https' &&
                                  {
                                    'chatgpt.com',
                                    'gemini.google.com',
                                    'accounts.google.com',
                                    'auth.openai.com',
                                    'auth0.openai.com',
                                  }.contains(origin?.host);
                              return webview.PermissionResponse(
                                resources: request.resources,
                                action: trusted && mounted && _visible
                                    ? webview.PermissionResponseAction.PROMPT
                                    : webview.PermissionResponseAction.DENY,
                              );
                            },
                            onLoadStop: (controller, url) {},
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// DOM selectors are intentionally limited to public composer/message elements.
// A site change falls back to displaying the website rather than using hidden APIs.
const _webImageStep = r'''
(async () => {
  const j = window.__fcImageJob;
  if (!j || j.cancelled) return {status:'action'};
  const result = (status, data) => ({status, marker:j.marker, phase:j.phase, data});
  if (!['chatgpt.com','gemini.google.com'].includes(location.hostname)) return result('action');
  if (document.readyState !== 'complete') return result('waiting');
  const editor = document.querySelector('#prompt-textarea, rich-textarea [contenteditable="true"], textarea[placeholder], [contenteditable="true"][role="textbox"]');
  function fillComposer() {
    if (!editor) return false;
    if (editor.tagName === 'TEXTAREA') {
      Object.getOwnPropertyDescriptor(HTMLTextAreaElement.prototype,'value').set.call(editor,j.prompt);
    } else {
      // execCommand silently fails when a native WebView is hidden/unfocused.
      // ProseMirror observes these DOM mutations and updates its document.
      const paragraph = document.createElement('p');
      paragraph.textContent = j.prompt;
      editor.replaceChildren(paragraph);
    }
    editor.dispatchEvent(new InputEvent('input', {bubbles:true,inputType:'insertText',data:j.prompt}));
    editor.dispatchEvent(new Event('change', {bubbles:true}));
    return (editor.value || editor.textContent || '').includes(j.marker);
  }
  const users = [...document.querySelectorAll('[data-message-author-role="user"], [class~="group/user-message"], user-query')];
  const own = users.find(e => e.textContent.includes(j.marker));
  if (own) j.phase = 'sent';
  const sendSelector = '[data-testid="send-button"], button.send-button, button[data-test-id="send-button"], button[aria-label="G\u1eedi"], button[aria-label="Send"], button[aria-label="Send message"], button[aria-label="Gửi tin nhắn"]';
  function composerScope() {
    // Limit upload evidence to this composer. Old chat images and unrelated
    // attachment containers elsewhere on the page are not upload confirmation.
    let node = editor?.parentElement;
    while (node && node !== document.body) {
      if (node.querySelector(sendSelector) &&
          !node.querySelector('[data-message-author-role], user-query, model-response')) return node;
      node = node.parentElement;
    }
    return null;
  }
  if (j.phase === 'prepare') {
    if (!editor) return result('action');
    if (!j.before) j.before = [...document.images].map(i => i.currentSrc || i.src);
    if (!j.promptFilled) {
      const draft = (editor.value || editor.textContent || '').trim();
      if (draft && !draft.includes(j.marker) && !/FC_IMAGE_\d+_\d+/.test(draft)) return result('action');
      j.promptFilled = fillComposer();
      if (!j.promptFilled) return result('action');
    }
    if (!j.image) { j.phase = 'ready'; return result('waiting'); }
    const inputs = [...document.querySelectorAll('input[type="file"]')];
    const scope = composerScope();
    const input = inputs.filter(e => !e.disabled &&
        (!e.accept || /image|\.png|\.jpe?g/i.test(e.accept)))
        .sort((a,b) => Number(!!scope?.contains(b)) - Number(!!scope?.contains(a)) ||
            Number(b.multiple) - Number(a.multiple))[0];
    if (!input) {
      const uploadItem = [...document.querySelectorAll('[role="menuitem"], button')].find(e =>
        /^(upload files|upload file|t\u1ea3i t\u1ec7p l\u00ean|t\u1ea3i t\u1ec7p)$/i.test((e.innerText || '').trim()) && e.getBoundingClientRect().width > 0);
      if (uploadItem) { uploadItem.click(); return result('waiting'); }
      if (!j.attachOpened) {
        const attach = document.querySelector('[data-testid="composer-plus-btn"], button[aria-label*="Upload"], button[aria-label*="upload"], button[aria-label*="Attach"], button[aria-label*="Tải tệp"], button[aria-label="Nội dung tải lên và công cụ"], button[aria-label="Uploads and tools"]');
        if (attach) { attach.click(); j.attachOpened = true; return result('waiting'); }
      }
      return result('action');
    }
    // Never silently drop the style references on a single-file picker.
    if (j.references?.length && !input.multiple) return result('action');
    const transfer = new DataTransfer();
    [j.image, ...(j.references || [])].forEach((data, index) => {
      const binary = atob(data), bytes = new Uint8Array(binary.length);
      for (let i=0; i<binary.length; i++) bytes[i] = binary.charCodeAt(i);
      const name = index === 0 ? 'flashcards-photo.png' : `style-reference-${index}.png`;
      transfer.items.add(new File([bytes], name, {type:'image/png'}));
    });
    input.files = transfer.files;
    j.expectedFiles = [...transfer.files].map(f => f.name);
    input.dispatchEvent(new Event('change', {bubbles:true}));
    j.attachmentsStable = 0;
    j.phase = 'ready';
    return result('waiting');
  }
  if (j.phase === 'ready') {
    if (!j.image) {
      if (!editor) return result('action');
      if (!(editor.value || editor.textContent || '').includes(j.marker)) {
        fillComposer(); return result('waiting');
      }
      const send = composerScope()?.querySelector(sendSelector);
      if (!send || send.disabled || j.cancelled) return result('action');
      j.phase = 'sent'; send.click(); return result('sent');
    }
    if (!j.expectedFiles?.length) j.expectedFiles = ['flashcards-photo.png', ...(j.references || []).map((_,i)=>`style-reference-${i+1}.png`)];
    if (editor && !(editor.value || editor.textContent || '').includes(j.marker)) {
      fillComposer();
      return result('waiting');
    }
    const scope = composerScope();
    if (!scope) return result('action');
    // A file input retaining File objects is not proof the website uploaded them.
    // Require named previews for the source and every style reference instead.
    const previews = [...scope.querySelectorAll('[data-testid*="attachment"], [data-testid*="file-thumbnail"], .file-preview, .attachment-container, [data-test-id*="file"], [data-test-id*="upload"], img, [data-filename], [title], [aria-label]')]
        .filter(e => !editor.contains(e) && e.getBoundingClientRect().width > 0 &&
            e.getBoundingClientRect().height > 0 && getComputedStyle(e).visibility !== 'hidden');
    const evidence = previews.map(e => [e.textContent, e.getAttribute('alt'),
        e.getAttribute('title'), e.getAttribute('aria-label'), e.getAttribute('data-filename')].filter(Boolean).join(' '));
    const expected = j.expectedFiles || [];
    let attached = expected.length > 0 && expected.every(name => evidence.some(text => text.includes(name)));
    // Gemini's mobile composer omits filenames. Verify the actual preview
    // pixels against every file in this job instead of counting old images.
    if (!attached && location.hostname === 'gemini.google.com') {
      try {
        const signature = image => {
          const canvas = document.createElement('canvas'); canvas.width=16; canvas.height=16;
          const ctx=canvas.getContext('2d'); ctx.fillStyle='#fff'; ctx.fillRect(0,0,16,16); ctx.drawImage(image,0,0,16,16);
          return [...ctx.getImageData(0,0,16,16).data];
        };
        if (!j.expectedPixels || j.pixelVersion !== 2) {
          j.pixelVersion = 2;
          j.expectedPixels = await Promise.all([j.image,...(j.references||[])].map(data => new Promise((resolve,reject)=>{
            const img=new Image(); img.onload=()=>{try{resolve(signature(img));}catch(e){reject(e);}};
            img.onerror=reject; img.src='data:image/png;base64,'+data;
          })));
        }
        const actual=[...scope.querySelectorAll('img.gem-attachment-style-img, .file-preview img')]
          .filter(img=>img.complete && img.naturalWidth>0 && img.getBoundingClientRect().width>0)
          .map(signature);
        const used=new Set();
        attached=j.expectedPixels.length===expected.length && j.expectedPixels.every(pixels=>{
          const index=actual.findIndex((sample,i)=>!used.has(i) &&
            pixels.reduce((sum,value,n)=>sum+Math.abs(value-sample[n]),0)/pixels.length<20);
          if(index<0)return false; used.add(index); return true;
        });
      } catch (_) { attached=false; }
    }
    const uploading = scope.querySelector('[role="progressbar"], [aria-busy="true"], [aria-label*="Uploading"], [aria-label*="Đang tải"]');
    const failed = scope.querySelector('[role="alert"], [data-testid*="upload-error"]');
    const send = scope.querySelector(sendSelector);

    if (attached && !uploading && !failed && send && !send.disabled && editor && (editor.value || editor.textContent).includes(j.marker)) {
      j.attachmentsStable = (j.attachmentsStable || 0) + 1;
      if (j.attachmentsStable < 2) return result('waiting');
      if (j.cancelled) return result('action');
      j.phase='sent'; send.click(); return result('sent');
    }
    j.attachmentsStable = 0;
    return result('action');
  }
  if (!own) return result('waiting');
  const nextUser = users.find(e => own.compareDocumentPosition(e) & Node.DOCUMENT_POSITION_FOLLOWING);
  const belongsToJob = e =>
      (own.compareDocumentPosition(e) & Node.DOCUMENT_POSITION_FOLLOWING) &&
      (!nextUser || (e.compareDocumentPosition(nextUser) & Node.DOCUMENT_POSITION_FOLLOWING));
  const responses = [...document.querySelectorAll('[data-message-author-role="assistant"], model-response')]
      .filter(belongsToJob);
  const generated = [...document.querySelectorAll('[class~="group/generated-image-preview"] img')]
      .filter(belongsToJob);
  if (!responses.length && !generated.length) return result('waiting');
  const generating = [...document.querySelectorAll('[data-testid="stop-button"], button[aria-label="Stop"], button[aria-label="Stop response"], button[aria-label="Dừng phản hồi"]')]
      .some(e => !e.disabled && e.getBoundingClientRect().width > 0 &&
          e.getBoundingClientRect().height > 0 && getComputedStyle(e).visibility !== 'hidden');
  const candidates = [...new Set([...generated, ...responses.flatMap(e => [...e.querySelectorAll('img')])])];
  if (j.textOnly) {
    if (generating || !responses.length) return result('waiting');
    const response = responses[responses.length - 1];
    const node = response.querySelector('.markdown, .markdown-main-panel, .model-response-text') || response;
    const text = (node.innerText || node.textContent || '').trim();
    const first = text.indexOf('{'), last = text.lastIndexOf('}');
    if (first < 0 || last <= first) return result('waiting');
    const json = text.slice(first, last + 1);
    try { JSON.parse(json); } catch (_) { return result('waiting'); }
    if (j.lastText !== json) { j.lastText = json; return result('waiting'); }
    return result('text', json);
  }
  const images = candidates.filter(i => i.complete &&
      i.naturalWidth >= 384 && i.naturalHeight >= 256 && !(j.before || []).includes(i.currentSrc || i.src));
  if (generating || !images.length) return result('waiting');
  const src = images[images.length-1].currentSrc || images[images.length-1].src;
  if (j.last !== src) { j.last=src; return result('waiting'); }
  try {
    const response = await fetch(src, {credentials:'include'});
    if (!response.ok) return result('download',src);
    const blob = await response.blob();
    if (blob.size === 0 || blob.size > 20000000) return result('download',src);
    const data = await new Promise((resolve,reject) => {
      const reader = new FileReader(); reader.onerror=reject;
      reader.onload=() => resolve(reader.result.split(',')[1]); reader.readAsDataURL(blob);
    });
    return result('image',data);
  } catch (_) {
    try {
      const image=images[images.length-1];
      const canvas=document.createElement('canvas'); canvas.width=image.naturalWidth; canvas.height=image.naturalHeight;
      canvas.getContext('2d').drawImage(image,0,0);
      const data=canvas.toDataURL('image/png').split(',')[1];
      if(data && data.length<28000000)return result('image',data);
    } catch (_) {}
    return result('download',src);
  }
})()
''';
