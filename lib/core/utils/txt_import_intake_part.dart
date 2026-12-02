part of flutterflashcard_main;

final _importNavigatorKey = GlobalKey<NavigatorState>();

String _txtContentFingerprint(String content) => crypto.sha256
    .convert(utf8.encode(TxtImportFormat.normalize(content)))
    .toString();

Map<String, String>? _decodeTxtDocument(Uint8List bytes) {
  String content;
  if (bytes.length >= 2 &&
      ((bytes[0] == 0xff && bytes[1] == 0xfe) ||
          (bytes[0] == 0xfe && bytes[1] == 0xff))) {
    if ((bytes.length - 2).isOdd) return null;
    final little = bytes[0] == 0xff;
    content = String.fromCharCodes([
      for (var i = 2; i + 1 < bytes.length; i += 2)
        little
            ? bytes[i] | (bytes[i + 1] << 8)
            : (bytes[i] << 8) | bytes[i + 1],
    ]);
  } else {
    try {
      content = utf8.decode(bytes);
    } on FormatException {
      return null;
    }
  }
  return {
    'content': content,
    'hash': crypto.sha256.convert(bytes).toString(),
    'contentHash': _txtContentFingerprint(content),
  };
}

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
  Timer? _scanTimer;
  bool _started = false;
  final Map<String, String> _scannedFiles = {};
  static const _seenKey = 'txtImport.seen.v1';

  void _scheduleScan() {
    _scanTimer?.cancel();
    _scanTimer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(drain()),
    );
  }

  void start() {
    if (kIsWeb || !Platform.isIOS) return;
    if (_started) return;
    _started = true;
    WidgetsBinding.instance.addObserver(this);
    channel.setMethodCallHandler((call) async {
      if (call.method == 'pendingImport') unawaited(drain());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => drain());
    _scheduleScan();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _scheduleScan();
      unawaited(drain());
    } else {
      _scanTimer?.cancel();
    }
  }

  Future<Map<String, dynamic>?> _nextDocument() async {
    final documents = await getApplicationDocumentsDirectory();
    final saved = await AppSettingsStore.getString(_seenKey);
    final seen = saved == null
        ? <String, dynamic>{}
        : Map<String, dynamic>.from(jsonDecode(saved));
    for (final directory in [
      documents,
      Directory(p.join(documents.path, 'Inbox')),
    ]) {
      if (!await directory.exists()) continue;
      final files = await directory
          .list(followLinks: false)
          .where(
            (e) => e is File && p.extension(e.path).toLowerCase() == '.txt',
          )
          .cast<File>()
          .toList();
      files.sort((a, b) => a.path.compareTo(b.path));
      for (final file in files) {
        final before = await file.stat();
        final signature =
            '${before.size}:${before.modified.microsecondsSinceEpoch}';
        if (_scannedFiles[file.path] == signature) continue;
        if (before.size == 0 ||
            before.size > 10 * 1024 * 1024 ||
            DateTime.now().difference(before.modified) <
                const Duration(seconds: 2))
          continue;
        final bytes = await file.readAsBytes();
        final after = await file.stat();
        if (before.size != after.size || before.modified != after.modified)
          continue;
        final decoded = bytes.length > 131072
            ? await compute(_decodeTxtDocument, bytes)
            : _decodeTxtDocument(bytes);
        if (decoded == null) {
          _scannedFiles[file.path] = signature;
          continue;
        }
        final hash = decoded['hash']!;
        final key = p.relative(file.path, from: documents.path);
        if (seen[key] == hash ||
            seen['_content:${decoded['contentHash']}'] == true) {
          _scannedFiles[file.path] = signature;
          continue;
        }
        return {
          'content': decoded['content'],
          'name': p.basenameWithoutExtension(file.path),
          '_documentKey': key,
          '_documentHash': hash,
          '_documentPath': file.path,
          '_documentSignature': signature,
        };
      }
    }
    return null;
  }

  Future<void> drain() async {
    if (_busy) return;
    final navigator = _importNavigatorKey.currentState;
    if (navigator == null) return;
    _busy = true;
    try {
      while (true) {
        final native = await channel.invokeMapMethod<String, dynamic>(
          'nextImport',
        );
        final pending = native ?? await _nextDocument();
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
        if (native != null) {
          await channel.invokeMethod('ackImport', pending['id']);
          final saved = await AppSettingsStore.getString(_seenKey);
          final seen = saved == null
              ? <String, dynamic>{}
              : Map<String, dynamic>.from(jsonDecode(saved));
          final hash = content.length > 131072
              ? await compute(_txtContentFingerprint, content)
              : _txtContentFingerprint(content);
          seen['_content:$hash'] = true;
          await AppSettingsStore.setString(_seenKey, jsonEncode(seen));
        } else {
          final saved = await AppSettingsStore.getString(_seenKey);
          final seen = saved == null
              ? <String, dynamic>{}
              : Map<String, dynamic>.from(jsonDecode(saved));
          seen[pending['_documentKey'] as String] = pending['_documentHash'];
          await AppSettingsStore.setString(_seenKey, jsonEncode(seen));
          _scannedFiles[pending['_documentPath'] as String] =
              pending['_documentSignature'] as String;
        }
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
