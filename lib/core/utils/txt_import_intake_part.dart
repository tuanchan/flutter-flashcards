part of flutterflashcard_main;

final _importNavigatorKey = GlobalKey<NavigatorState>();

class TxtImportFormat {
  static String normalize(String text) => text
      .replaceFirst(RegExp(r'^\uFEFF'), '')
      .replaceAll('\r\n', '\n')
      .replaceAll('\r', '\n');

  static String detect(String text) {
    final lines = normalize(
      text,
    ).split('\n').where((s) => s.trim().isNotEmpty).take(100).toList();
    const candidates = ['\t', '|', '_', ';', ' = ', ' - ', ': ', ':'];
    var best = '\t';
    var score = 0;
    for (final delimiter in candidates) {
      final hits = lines.where((line) {
        final index = line.indexOf(delimiter);
        return index > 0 &&
            line.substring(index + delimiter.length).trim().isNotEmpty;
      }).length;
      if (hits > score) {
        score = hits;
        best = delimiter;
      }
    }
    return best;
  }
}

class TxtImportIntake with WidgetsBindingObserver {
  static final instance = TxtImportIntake();
  static const channel = MethodChannel('flashcards/txt_import');
  bool _busy = false;

  void start() {
    if (kIsWeb || !Platform.isIOS) return;
    WidgetsBinding.instance.addObserver(this);
    channel.setMethodCallHandler((call) async {
      if (call.method == 'pendingImport') unawaited(drain());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => drain());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(drain());
  }

  Future<void> drain() async {
    if (_busy) return;
    final navigator = _importNavigatorKey.currentState;
    if (navigator == null) return;
    _busy = true;
    try {
      while (true) {
        final pending = await channel.invokeMapMethod<String, dynamic>(
          'nextImport',
        );
        if (pending == null) break;
        final content = pending['content'] as String? ?? '';
        final title = pending['name'] as String? ?? 'Import TXT';
        // Keep the native inbox until the page has been successfully opened.
        final route = MaterialPageRoute<void>(
          builder: (_) => CreateCoursePage(
            initialImportContent: content,
            initialImportName: title,
            initialImportLanguage: pending['language'] as String?,
          ),
        );
        final closed = navigator.push(route);
        await channel.invokeMethod('ackImport', pending['id']);
        await closed;
      }
    } catch (error) {
      await ServerLogService.write(
        'import.intake_error',
        details: {'error': error},
      );
    } finally {
      _busy = false;
    }
  }
}
