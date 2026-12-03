part of flutterflashcard_main;

class _SavedSpeakingDialogue {
  final String id, title, provider;
  final int count;
  final DateTime createdAt;
  const _SavedSpeakingDialogue({
    required this.id,
    required this.title,
    required this.provider,
    required this.count,
    required this.createdAt,
  });
}

class _LoadedSpeakingDialogue {
  final String id;
  final Map<String, dynamic> script;
  final Map<int, String> audioPaths;
  const _LoadedSpeakingDialogue(this.id, this.script, this.audioPaths);
}

class _SpeakingLibraryStore {
  static Future<Directory> _root() async {
    final root = Directory(
      p.join((await getApplicationSupportDirectory()).path, 'speaking_library'),
    );
    await root.create(recursive: true);
    return root;
  }

  static Future<Directory> _folder(String id) async {
    if (!RegExp(r'^\d+-[a-f0-9]{16}$').hasMatch(id)) {
      throw const FormatException('Bản lưu không hợp lệ.');
    }
    final root = await _root();
    return Directory(p.join(root.path, id));
  }

  static Future<List<_SavedSpeakingDialogue>> list() async {
    final root = await _root();
    final result = <_SavedSpeakingDialogue>[];
    await for (final entity in root.list(followLinks: false)) {
      if (entity is! Directory) continue;
      try {
        final id = p.basename(entity.path);
        if (!RegExp(r'^\d+-[a-f0-9]{16}$').hasMatch(id)) continue;
        final file = File(p.join(entity.path, 'script.json'));
        if (!await file.exists()) continue;
        final data =
            jsonDecode(await file.readAsString()) as Map<String, dynamic>;
        result.add(
          _SavedSpeakingDialogue(
            id: id,
            title: (data['title'] ?? 'Hội thoại').toString(),
            provider: (data['voiceConfig']?['provider'] ?? 'edge').toString(),
            count: (data['messages'] as List).length,
            createdAt: DateTime.parse(data['savedAt'] as String),
          ),
        );
      } catch (_) {
        /* One damaged entry must not block the rest of the library. */
      }
    }
    result.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return result;
  }

  static Future<_LoadedSpeakingDialogue> load(String id) async {
    final folder = await _folder(id);
    final file = File(p.join(folder.path, 'script.json'));
    final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    if (data['version'] != 1 || data['voiceConfig'] is! Map) {
      throw const FormatException('Bản lưu không hợp lệ.');
    }
    final messages = data['messages'] as List;
    if (messages.isEmpty || messages.length > 100)
      throw const FormatException('Script đã lưu không hợp lệ.');
    final paths = <int, String>{};
    for (var i = 0; i < messages.length; i++) {
      final name = messages[i]['audioFile']?.toString() ?? '';
      if (!RegExp(r'^line_\d+\.(mp3|wav)$').hasMatch(name)) {
        throw const FormatException('Bản lưu thiếu âm thanh.');
      }
      final audio = File(p.join(folder.path, name));
      if (!await audio.exists() || await audio.length() <= 44) {
        throw const FormatException('Không tìm thấy âm thanh của bản lưu.');
      }
      paths[i] = audio.path;
    }
    return _LoadedSpeakingDialogue(id, data, paths);
  }

  static Future<_LoadedSpeakingDialogue> save({
    required String title,
    required List<Map<String, dynamic>> lines,
    required Future<File> Function(int) audioAt,
    required SpeakingTtsConfig config,
    required bool freeMode,
    bool adaptiveMode = false,
    String adaptiveContext = '',
    required bool Function() cancelled,
  }) async {
    final now = DateTime.now();
    final entropy = List<int>.generate(
      16,
      (_) => math.Random.secure().nextInt(256),
    );
    final suffix = crypto.sha256.convert(entropy).toString().substring(0, 16);
    final id = '${now.microsecondsSinceEpoch}-$suffix';
    final folder = await _folder(id);
    await folder.create();
    try {
      final messages = <Map<String, dynamic>>[];
      for (var i = 0; i < lines.length; i++) {
        if (cancelled()) throw SpeakingTtsCancelled();
        final audio = await audioAt(i);
        if (cancelled()) throw SpeakingTtsCancelled();
        final name =
            'line_${i.toString().padLeft(3, '0')}${p.extension(audio.path)}';
        await audio.copy(p.join(folder.path, name));
        final line = lines[i];
        messages.add({
          'role': line['user'] == true ? 'user' : 'ai',
          'text': line['text'],
          'vietnamese': line['vietnamese'],
          'vietnamesePronunciation': line['pronunciation'],
          'languageCode': line['languageCode'],
          'audioFile': name,
        });
      }
      if (cancelled()) throw SpeakingTtsCancelled();
      final data = <String, dynamic>{
        'version': 1,
        'title': title,
        'savedAt': now.toUtc().toIso8601String(),
        'messages': messages,
        'voiceConfig': config.toJson(),
        'freeMode': freeMode,
        'adaptiveMode': adaptiveMode,
        'adaptiveContext': adaptiveContext,
      };
      final temp = File(p.join(folder.path, 'script.json.part'));
      await temp.writeAsString(jsonEncode(data), flush: true);
      if (cancelled()) throw SpeakingTtsCancelled();
      await temp.rename(p.join(folder.path, 'script.json'));
      return _LoadedSpeakingDialogue(id, data, {
        for (var i = 0; i < messages.length; i++)
          i: p.join(folder.path, messages[i]['audioFile'] as String),
      });
    } catch (_) {
      if (await folder.exists()) await folder.delete(recursive: true);
      rethrow;
    }
  }

  static Future<void> delete(String id) async {
    final folder = await _folder(id);
    if (await folder.exists()) await folder.delete(recursive: true);
  }

  static Future<String> title(String id) async {
    final folder = await _folder(id);
    final data =
        jsonDecode(
              await File(p.join(folder.path, 'script.json')).readAsString(),
            )
            as Map<String, dynamic>;
    return data['title'].toString();
  }

  static Future<void> rename(String id, String name) async {
    final title = name.trim();
    if (title.isEmpty || title.length > 80)
      throw const FormatException('Tên cần có từ 1 đến 80 ký tự.');
    final folder = await _folder(id);
    final file = File(p.join(folder.path, 'script.json'));
    final data = jsonDecode(await file.readAsString()) as Map<String, dynamic>;
    data['title'] = title;
    final temporary = File(p.join(folder.path, 'rename.json.part'));
    try {
      await temporary.writeAsString(jsonEncode(data), flush: true);
      await temporary.rename(file.path);
    } finally {
      if (await temporary.exists()) await temporary.delete();
    }
  }
}

extension SpeakingLibraryActions on _SpeakingPracticePageState {
  Future<File> _audioForLine(
    Map<String, dynamic> line,
    SpeakingTtsConfig config,
    String key,
  ) async {
    final index = _lines.indexOf(line);
    final savedPath = _savedAudioPaths[index];
    if (savedPath != null) {
      final file = File(savedPath);
      if (await file.exists() && await file.length() > 44) return file;
      throw const FormatException(
        'Âm thanh đã lưu bị thiếu. Hãy mở lại danh sách để kiểm tra.',
      );
    }
    return _voiceClient.audio(
      text: line['text'] as String,
      language: line['languageCode'] as String,
      config: config,
      apiKey: key,
    );
  }

  Future<void> _saveDialogue() async {
    if (_busy || _savingDialogue || _lines.isEmpty || _savedDialogueId != null)
      return;
    final lines = _lines, config = _voiceConfig, title = _title;
    _updateVoiceState(() {
      _savingDialogue = true;
      _error = '';
    });
    try {
      final key = await _voiceApiKey(config);
      final saved = await _SpeakingLibraryStore.save(
        title: title,
        lines: lines,
        audioAt: (i) {
          if (!mounted || !identical(_lines, lines))
            throw SpeakingTtsCancelled();
          _updateVoiceState(
            () => _audioStatus = 'Đang lưu ${i + 1}/${lines.length} câu…',
          );
          return _audioForLine(lines[i], config, key);
        },
        config: config,
        freeMode: _free,
        adaptiveMode: _liveDialogue,
        adaptiveContext: _liveContext,
        cancelled: () => !mounted || !identical(_lines, lines),
      );
      if (!mounted || !identical(_lines, lines)) return;
      _updateVoiceState(() {
        _savedDialogueId = saved.id;
        _savedAudioPaths = saved.audioPaths;
        _audioStatus = 'Đã lưu script và âm thanh.';
      });
    } on SpeakingTtsCancelled {
      /* Leaving the page cancels this save. */
    } catch (error) {
      if (mounted)
        _updateVoiceState(() {
          _audioStatus = '';
          _error = error is FormatException
              ? error.message
              : 'Chưa lưu được hội thoại. Hãy thử lại.';
        });
    } finally {
      if (mounted) _updateVoiceState(() => _savingDialogue = false);
    }
  }

  Future<void> _openLibrary() async {
    if (_savingDialogue || _busy || _libraryOpen) return;
    _libraryOpen = true;
    try {
      await _stopPlayback();
      if (!mounted) return;
      final saved = await Navigator.push<_LoadedSpeakingDialogue>(
        context,
        MaterialPageRoute(builder: (_) => const _SpeakingLibraryPage()),
      );
      if (!mounted) return;
      if (saved == null) {
        final currentId = _savedDialogueId;
        if (currentId != null) {
          try {
            final title = await _SpeakingLibraryStore.title(currentId);
            if (mounted && _savedDialogueId == currentId)
              _updateVoiceState(() => _title = title);
          } on FileSystemException {
            if (mounted && _savedDialogueId == currentId)
              _updateVoiceState(() {
                _savedDialogueId = null;
                _savedAudioPaths = {};
                _audioStatus = '';
              });
          }
        }
        return;
      }
      _apply(
        jsonEncode(saved.script),
        savedAudio: saved.audioPaths,
        savedId: saved.id,
        savedVoiceConfig: SpeakingTtsConfig.fromJson(
          Map<String, dynamic>.from(saved.script['voiceConfig'] as Map),
        ),
      );
      _updateVoiceState(() {
        _free = saved.script['freeMode'] == true;
        _audioStatus = 'Đã mở bản lưu.';
      });
    } finally {
      _libraryOpen = false;
    }
  }
}

class _SpeakingLibraryPage extends StatefulWidget {
  const _SpeakingLibraryPage();
  @override
  State<_SpeakingLibraryPage> createState() => _SpeakingLibraryPageState();
}

class _SpeakingLibraryPageState extends State<_SpeakingLibraryPage> {
  List<_SavedSpeakingDialogue> _items = [];
  bool _loading = true;
  String _error = '';
  String? _opening;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await _SpeakingLibraryStore.list();
      if (mounted)
        setState(() {
          _items = items;
          _loading = false;
        });
    } catch (_) {
      if (mounted)
        setState(() {
          _loading = false;
          _error = 'Không đọc được danh sách đã lưu.';
        });
    }
  }

  Future<void> _open(_SavedSpeakingDialogue item) async {
    if (_opening != null) return;
    setState(() {
      _opening = item.id;
      _error = '';
    });
    try {
      final saved = await _SpeakingLibraryStore.load(item.id);
      if (mounted) Navigator.pop(context, saved);
    } catch (error) {
      if (mounted)
        setState(
          () => _error = error is FormatException
              ? error.message
              : 'Không mở được bản lưu.',
        );
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  Future<void> _delete(_SavedSpeakingDialogue item) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => AppAlertDialog(
        title: const AppText('Xóa hội thoại?'),
        content: const AppText('Xóa cả script và âm thanh đã lưu.'),
        actions: [
          AppTextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          AppTextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    try {
      await _SpeakingLibraryStore.delete(item.id);
      await _load();
    } catch (_) {
      if (mounted) setState(() => _error = 'Chưa xóa được bản lưu.');
    }
  }

  Future<void> _rename(_SavedSpeakingDialogue item) async {
    if (_opening != null) return;
    final name = await showAppDialog<String>(
      context: context,
      builder: (_) => _RenameSpeakingDialogueDialog(title: item.title),
    );
    if (name == null || !mounted || name.trim() == item.title) return;
    setState(() {
      _opening = item.id;
      _error = '';
    });
    try {
      await _SpeakingLibraryStore.rename(item.id, name);
      await _load();
    } catch (error) {
      if (mounted)
        setState(
          () => _error = error is FormatException
              ? error.message
              : 'Chưa đổi được tên. Hãy thử lại.',
        );
    } finally {
      if (mounted) setState(() => _opening = null);
    }
  }

  @override
  Widget build(BuildContext context) => appScaffold(
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                StudipheIconButton(
                  liquidGlass: AppAppearance.liquidGlass,
                  onPressed: () => Navigator.pop(context),
                  icon: const AppIcon(Icons.arrow_back_rounded),
                ),
                const Expanded(
                  child: AppText(
                    'HỘI THOẠI ĐÃ LƯU',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ),
          if (_error.isNotEmpty)
            Padding(padding: const EdgeInsets.all(16), child: AppText(_error)),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _items.isEmpty
                ? const Center(child: AppText('Chưa có hội thoại đã lưu.'))
                : ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    itemCount: _items.length,
                    itemBuilder: (context, index) {
                      final item = _items[index],
                          date = item.createdAt.toLocal();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: AppSurface(
                          glassSurface: true,
                          decoration: BoxDecoration(
                            color: AiUiColors.of(context).panel,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ListTile(
                            onTap: () => _open(item),
                            leading: _opening == item.id
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const AppIcon(Icons.forum_outlined),
                            title: AppText(
                              item.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: AppText(
                              '${item.count} câu · ${item.provider == 'gemini' ? 'Gemini' : 'Edge TTS'} · ${date.day}/${date.month}/${date.year}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                StudipheIconButton(
                                  liquidGlass: AppAppearance.liquidGlass,
                                  tooltip: 'Đổi tên',
                                  onPressed: _opening != null
                                      ? null
                                      : () => _rename(item),
                                  icon: const AppIcon(
                                    Icons.drive_file_rename_outline_rounded,
                                  ),
                                ),
                                StudipheIconButton(
                                  liquidGlass: AppAppearance.liquidGlass,
                                  tooltip: 'Xóa',
                                  onPressed: _opening != null
                                      ? null
                                      : () => _delete(item),
                                  icon: const AppIcon(
                                    Icons.delete_outline_rounded,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    ),
  );
}

class _RenameSpeakingDialogueDialog extends StatefulWidget {
  final String title;
  const _RenameSpeakingDialogueDialog({required this.title});
  @override
  State<_RenameSpeakingDialogueDialog> createState() =>
      _RenameSpeakingDialogueDialogState();
}

class _RenameSpeakingDialogueDialogState
    extends State<_RenameSpeakingDialogueDialog> {
  late final TextEditingController _name;
  String? _error;
  @override
  void initState() {
    super.initState();
    _name = TextEditingController(text: widget.title);
    _name.selection = TextSelection(
      baseOffset: 0,
      extentOffset: _name.text.length,
    );
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Nhập tên hội thoại.');
      return;
    }
    Navigator.pop(context, name);
  }

  @override
  Widget build(BuildContext context) => AppAlertDialog(
    title: const AppText('Đổi tên'),
    content: SizedBox(
      width: 360,
      child: TextField(
        controller: _name,
        autofocus: true,
        maxLength: 80,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          labelText: 'Tên hội thoại',
          errorText: _error,
        ),
        onSubmitted: (_) => _save(),
      ),
    ),
    actions: [
      AppTextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Hủy'),
      ),
      AppElevatedButton(
        onPressed: _save,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppUi.primary,
          foregroundColor: Colors.white,
        ),
        child: const Text('Lưu'),
      ),
    ],
  );
}
