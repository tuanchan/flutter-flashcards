part of flutterflashcard_main;

class SpeakingPracticePage extends StatefulWidget {
  final int? initialCourseId;
  const SpeakingPracticePage({super.key, this.initialCourseId});
  @override
  State<SpeakingPracticePage> createState() => _SpeakingPracticePageState();
}

class _SpeakingPracticePageState extends State<SpeakingPracticePage> {
  final _topic = TextEditingController();
  final _reply = TextEditingController();
  String _replyStatus = '';
  static const _windowsSpeechChannel = MethodChannel('speech_to_text_windows');
  List<Map<String, String>> _microphones = [];
  String _microphoneId = '';
  bool _loadingMicrophones = false;

  Future<void> _loadMicrophones() async {
    if (kIsWeb || !Platform.isWindows || _loadingMicrophones) return;
    setState(() => _loadingMicrophones = true);
    try {
      final devices = await _windowsSpeechChannel.invokeListMethod<dynamic>(
        'inputDevices',
      );
      final preferred = await const FlutterSecureStorage().read(
        key: 'speaking.windows.microphoneLabel',
      );
      if (!mounted) return;
      setState(() {
        _microphones = [
          for (final device in devices ?? [])
            {
              'id': device['id'].toString(),
              'label': device['label'].toString(),
            },
        ];
        _microphoneId =
            _microphones
                .where((device) => device['label'] == preferred)
                .firstOrNull?['id'] ??
            '';
      });
    } catch (_) {
      if (mounted)
        setState(
          () => _replyStatus =
              'Chưa tải được micro. Hãy tắt app và chạy lại runwindow.bat để cập nhật phần Windows.',
        );
    } finally {
      if (mounted) setState(() => _loadingMicrophones = false);
    }
  }

  Widget _microphonePicker() => Row(
    children: [
      Expanded(
        child: _select<String>(
          'Microphone',
          _microphoneId,
          [
            const AppDropdownMenuItem(
              value: '',
              child: AppText('Micro mặc định'),
            ),
            for (final device in _microphones)
              AppDropdownMenuItem(
                value: device['id']!,
                child: AppText(
                  device['label']!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          (value) async {
            if (value == null || _recording != null || _busy) return;
            setState(() => _microphoneId = value);
            final label =
                _microphones
                    .where((device) => device['id'] == value)
                    .firstOrNull?['label'] ??
                '';
            await const FlutterSecureStorage().write(
              key: 'speaking.windows.microphoneLabel',
              value: label,
            );
          },
        ),
      ),
      StudipheIconButton(
        liquidGlass: AppAppearance.liquidGlass,
        tooltip: 'Làm mới micro',
        onPressed: _loadingMicrophones || _recording != null || _busy
            ? null
            : _loadMicrophones,
        icon: const Icon(Icons.refresh_rounded),
      ),
    ],
  );

  Future<void> _selectWindowsMicrophone() async {
    if (!kIsWeb && Platform.isWindows) {
      await _windowsSpeechChannel.invokeMethod<void>(
        'selectInput',
        _microphoneId,
      );
    }
  }

  final _conversationScroll = ScrollController();
  bool _adaptive = false, _liveDialogue = false;
  bool _submittingReply = false;
  String _liveContext = '';
  int _turnSession = 0;
  Map<String, dynamic>? _pendingTurn;
  String _pendingTitle = '';
  final _voiceClient = SpeakingTtsClient();
  late final _audio = AudioPlayer();
  final _windowsDebugAudio = WindowsDebugAudioPlayer();
  bool get _useWindowsDebugAudio => kDebugMode && !kIsWeb && Platform.isWindows;
  SpeakingTtsConfig _voiceConfig = const SpeakingTtsConfig();
  String _geminiVoiceKey = '';
  List<Map<String, String>> _edgeVoiceOptions = [];
  int _audioSession = 0;
  int? _audioLoadingIndex, _playingIndex;
  String _audioStatus = '';
  bool _useSharedGeminiKey = true;
  bool _voiceSettingsOpen = false;
  bool _savingDialogue = false;
  bool _libraryOpen = false;
  String? _savedDialogueId;
  Map<int, String> _savedAudioPaths = {};
  final _speech = stt.SpeechToText();
  List<CourseListItem> _courses = [];
  List<Map<String, dynamic>> _lines = [];
  int? _courseId;
  int? _recording;
  int _speechSession = 0;
  String _source = 'course', _language = 'en-US', _difficulty = 'Cơ bản';
  String _tense = 'Present Simple', _title = 'Hội thoại luyện nói', _error = '';
  bool _customLanguage = false, _free = false, _vietnamese = false;
  bool _settings = true, _busy = false, _loading = true;
  void _updateVoiceState(VoidCallback update) {
    if (mounted) setState(update);
  }

  static const _languages = {
    'en-US': 'Tiếng Anh',
    'zh-TW': 'Tiếng Trung',
    'ja-JP': 'Tiếng Nhật',
    'ko-KR': 'Tiếng Hàn',
    'de-DE': 'Tiếng Đức',
    'fr-FR': 'Tiếng Pháp',
    'es-ES': 'Tiếng Tây Ban Nha',
    'vi-VN': 'Tiếng Việt',
  };
  static const _tenses = [
    'Present Simple',
    'Present Continuous',
    'Present Perfect',
    'Past Simple',
    'Past Continuous',
    'Past Perfect',
    'Future Simple',
  ];
  String get _languageCode {
    if (_customLanguage || _source == 'topic') return _language;
    final course = _courses.where((c) => c.id == _courseId).firstOrNull;
    return course?.languageCode.isNotEmpty == true
        ? course!.languageCode
        : _language;
  }

  @override
  void initState() {
    super.initState();
    _courseId = widget.initialCourseId;
    _load();
    if (!kIsWeb && Platform.isWindows) unawaited(_loadMicrophones());
  }

  Future<void> _load() async {
    try {
      await _loadVoiceSettings();
      await AppDatabase.instance.ensureTopicSchema();
      final db = await AppDatabase.instance.database;
      final rows = await db.rawQuery('''SELECT c.id, c.topicId,
        COALESCE(t.name, '') AS topicName, c.title, c.languageCode,
        COUNT(cards.id) AS cardCount FROM courses c
        LEFT JOIN topics t ON t.id = c.topicId AND t.deletedAt IS NULL
        LEFT JOIN cards ON cards.courseId = c.id AND cards.deletedAt IS NULL AND cards.isHidden = 0
        WHERE c.deletedAt IS NULL GROUP BY c.id ORDER BY c.title''');
      if (!mounted) return;
      setState(() {
        _courses = rows.map(CourseListItem.fromMap).toList();
        if (!_courses.any((c) => c.id == _courseId))
          _courseId = _courses.firstOrNull?.id;
        _loading = false;
      });
    } catch (_) {
      if (mounted)
        setState(() {
          _loading = false;
          _error = 'Không tải được học phần hoặc giọng đọc.';
        });
    }
  }

  @override
  void dispose() {
    _topic.dispose();
    _reply.dispose();
    _conversationScroll.dispose();
    _turnSession++;
    _audioSession++;
    _voiceClient.dispose();
    _windowsDebugAudio.dispose();
    if (!_useWindowsDebugAudio) unawaited(_audio.dispose());
    _speechSession++;
    _speech.cancel();
    super.dispose();
  }

  Future<String> _prompt() async {
    final course = _courses.where((c) => c.id == _courseId).firstOrNull;
    if (_source != 'topic' && course == null)
      throw const FormatException('Hãy chọn học phần.');
    if (_source == 'topic' && _topic.text.trim().isEmpty)
      throw const FormatException('Hãy nhập chủ đề.');
    var vocabulary = '';
    if (_source != 'topic') {
      final db = await AppDatabase.instance.database;
      final cards = await db.query(
        'cards',
        columns: ['term', 'definition'],
        where: 'courseId = ? AND deletedAt IS NULL AND isHidden = 0',
        whereArgs: [_courseId],
        orderBy: 'position ASC',
        limit: 90,
      );
      vocabulary = jsonEncode(cards);
    }
    final count = _difficulty == 'Nâng cao'
        ? 14
        : _difficulty == 'Khó'
        ? 10
        : 6;
    return '''Tạo hội thoại luyện nói tự nhiên gồm $count lượt xen kẽ AI và người học.
Ngôn ngữ: $_languageCode. Độ khó: $_difficulty.
Chủ đề: ${_source == 'topic' ? _topic.text.trim() : course?.title}.
${_source == 'tense' ? 'Tập trung sử dụng thì/ngữ pháp: $_tense.' : ''}
Từ vựng học phần (dùng tự nhiên, không bắt buộc dùng hết): $vocabulary
Chỉ trả JSON: {"title":"...","languageCode":"$_languageCode","messages":[
{"role":"ai","text":"...","vietnamese":"bản dịch tiếng Việt","vietnamesePronunciation":"cách đọc gần đúng bằng tiếng Việt"},
{"role":"user","text":"...","vietnamese":"...","vietnamesePronunciation":"..."}]}.
Không bọc Markdown.''';
  }

  void _apply(
    String raw, {
    Map<int, String> savedAudio = const {},
    String? savedId,
    SpeakingTtsConfig? savedVoiceConfig,
  }) {
    final cleaned = raw
        .trim()
        .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
        .replaceFirst(RegExp(r'\s*```$'), '');
    final decoded = jsonDecode(cleaned);
    final data = decoded is List
        ? <String, dynamic>{'messages': decoded}
        : Map<String, dynamic>.from(decoded as Map);
    final messages = data['messages'];
    if (messages is! List || messages.isEmpty || messages.length > 100) {
      throw const FormatException('Script cần có từ 1 đến 100 messages.');
    }
    final lines = <Map<String, dynamic>>[];
    for (final item in messages) {
      if (item is! Map) continue;
      final text = (item['text'] ?? item['message'] ?? item['content'] ?? '')
          .toString()
          .trim();
      if (text.isEmpty) continue;
      final role = (item['role'] ?? item['speaker'] ?? '')
          .toString()
          .toLowerCase();
      lines.add({
        'text': text,
        'user':
            ['user', 'right'].contains(role) ||
            (!['ai', 'assistant', 'left'].contains(role) && lines.length.isOdd),
        'vietnamese': (item['vietnamese'] ?? item['translation'] ?? '')
            .toString(),
        'pronunciation':
            (item['vietnamesePronunciation'] ?? item['pronunciation'] ?? '')
                .toString(),
        'transcript': '',
        'showHint': false,
        'languageCode':
            (item['languageCode'] ??
                    data['languageCode'] ??
                    data['targetLanguageCode'] ??
                    _languageCode)
                .toString(),
      });
    }
    if (lines.isEmpty)
      throw const FormatException('Script không có câu thoại hợp lệ.');
    _turnSession++;
    _voiceClient.cancel();
    unawaited(_stopPlayback());
    _speechSession++;
    _speech.cancel();
    setState(() {
      _lines = lines;
      _liveDialogue = data['adaptiveMode'] == true;
      _adaptive = _liveDialogue;
      _liveContext = (data['adaptiveContext'] ?? '').toString();
      _pendingTurn = null;
      _savedDialogueId = savedId;
      _savedAudioPaths = Map.of(savedAudio);
      if (savedVoiceConfig != null) _voiceConfig = savedVoiceConfig;
      _audioStatus = '';
      _recording = null;
      _error = '';
      _title = (data['title'] ?? 'Hội thoại luyện nói').toString();
      _settings = false;
    });
    unawaited(_prepareDialogueAudio());
  }

  Future<void> _generate() async {
    if (_busy || _savingDialogue) return;
    if (_adaptive) {
      await _startAdaptive();
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final prompt = await _prompt();
      final result = await AppAi.generateJsonWithChatFallback(
        context,
        prompt,
        maxOutputTokens: 7000,
        isValid: (value) => value is List
            ? value.isNotEmpty
            : value is Map &&
                  value['messages'] is List &&
                  (value['messages'] as List).isNotEmpty,
      );
      if (mounted) {
        _apply(result);
        final first = _lines.where((line) => line['user'] != true).firstOrNull;
        if (first != null) unawaited(_speak(first));
      }
    } catch (e) {
      if (mounted)
        setState(
          () => _error = e is FormatException
              ? e.message
              : 'Không tạo được hội thoại. Kiểm tra cấu hình AI và kết nối.',
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startAdaptive() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final contextPrompt = await _prompt();
      if (!mounted) return;
      _turnSession++;
      _voiceClient.cancel();
      await _stopPlayback();
      _speechSession++;
      await _speech.cancel();
      if (!mounted) return;
      setState(() {
        _lines = [];
        _savedAudioPaths = {};
        _savedDialogueId = null;
        _liveDialogue = true;
        _liveContext = contextPrompt;
        _pendingTurn = null;
        _reply.clear();
        _replyStatus = '';
        _recording = null;
        _audioStatus = '';
        _settings = false;
      });
    } catch (_) {
      if (mounted)
        setState(() => _error = 'Hãy chọn học phần hoặc nhập chủ đề.');
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    await _nextAdaptiveTurn();
  }

  Future<void> _sendReply() async {
    if (_busy ||
        _savingDialogue ||
        _submittingReply ||
        !_liveDialogue ||
        _reply.text.trim().isEmpty ||
        _lines.isEmpty ||
        _lines.last['user'] == true)
      return;
    final text = _reply.text.trim();
    final lines = _lines;
    _submittingReply = true;
    setState(() => _busy = true);
    try {
      _speechSession++;
      await _speech.stop();
      await _stopPlayback();
      if (!mounted || !identical(lines, _lines)) return;
      setState(() {
        _lines.add({
          'user': true,
          'text': text,
          'vietnamese': '',
          'pronunciation': '',
          'transcript': '',
          'showHint': true,
          'languageCode': _lines.lastOrNull?['languageCode'] ?? _languageCode,
        });
        _reply.clear();
        _replyStatus = '';
        _recording = null;
        _savedDialogueId = null;
        _pendingTurn = null;
        _busy = false;
      });
      await _nextAdaptiveTurn();
    } catch (_) {
      if (mounted)
        setState(() => _error = 'Chưa gửi được câu trả lời. Hãy thử lại.');
    } finally {
      _submittingReply = false;
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _nextAdaptiveTurn() async {
    if (_busy || _savingDialogue || !_liveDialogue) return;
    final session = ++_turnSession;
    final config = _voiceConfig;
    setState(() {
      _busy = true;
      _error = '';
    });
    _scrollToLatest();
    try {
      var line = _pendingTurn;
      if (line == null) {
        final history = jsonEncode(
          _lines
              .map(
                (item) => {
                  'role': item['user'] == true ? 'user' : 'ai',
                  'text': item['text'],
                },
              )
              .toList(),
        );
        final raw = await AppAi.generateJsonWithChatFallback(
          context,
          '''$_liveContext
OVERRIDE: This is a live conversation. Generate ONLY ONE short AI utterance,
one sentence that responds naturally to the learner's most recent answer and
keeps the conversation going. On the first turn, greet and ask one question.
Never invent the learner's answer. Match the requested language and difficulty.
Conversation so far: $history
Return only JSON: {"title":"short title","text":"AI utterance",
"languageCode":"target locale","vietnamese":"Vietnamese translation",
"vietnamesePronunciation":"Vietnamese phonetic guide"}.''',
          maxOutputTokens: 1400,
          isValid: (value) =>
              value is Map &&
              (value['text'] ?? '').toString().trim().isNotEmpty,
        );
        if (!mounted || session != _turnSession) return;
        final clean = raw
            .trim()
            .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
            .replaceFirst(RegExp(r'\s*```$'), '');
        final data = Map<String, dynamic>.from(jsonDecode(clean) as Map);
        final text = (data['text'] ?? '').toString().trim();
        if (text.isEmpty)
          throw const FormatException('AI chưa trả về câu thoại.');
        _pendingTitle = (data['title'] ?? _title).toString();
        line = {
          'user': false,
          'text': text,
          'vietnamese': (data['vietnamese'] ?? '').toString(),
          'pronunciation': (data['vietnamesePronunciation'] ?? '').toString(),
          'languageCode': (data['languageCode'] ?? _languageCode).toString(),
          'transcript': '',
          'showHint': true,
        };
        _pendingTurn = line;
      }
      final key = await _voiceApiKey(config);
      final file = await _voiceClient.audio(
        text: line['text'] as String,
        language: line['languageCode'] as String,
        config: config,
        apiKey: key,
      );
      if (!mounted || session != _turnSession) return;
      setState(() {
        _savedAudioPaths[_lines.length] = file.path;
        _lines.add(line!);
        if (_lines.length == 1) _title = _pendingTitle;
        _pendingTurn = null;
        _savedDialogueId = null;
        _busy = false;
      });
      _scrollToLatest();
      unawaited(_speak(line));
    } catch (error) {
      if (mounted && session == _turnSession)
        setState(() {
          _error = error is FormatException
              ? error.message
              : 'Chưa chuẩn bị được câu thoại và âm thanh. Hãy thử lại.';
        });
    } finally {
      if (mounted && session == _turnSession) setState(() => _busy = false);
    }
  }

  void _scrollToLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_conversationScroll.hasClients) return;
      final end = _conversationScroll.position.maxScrollExtent;
      if (MediaQuery.disableAnimationsOf(context)) {
        _conversationScroll.jumpTo(end);
      } else {
        unawaited(
          _conversationScroll.animateTo(
            end,
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOut,
          ),
        );
      }
    });
  }

  Future<void> _listenReply() async {
    if (_busy || _savingDialogue) return;
    if (_recording != null) {
      await _speech.stop();
      if (mounted) setState(() => _recording = null);
      return;
    }
    await _stopPlayback();
    if (!mounted) return;
    final session = ++_speechSession;
    final original = _reply.text.trim();
    var heard = false;
    try {
      final ready = await _speech.initialize();
      _speech.errorListener = (error) {
        if (mounted && session == _speechSession)
          setState(() {
            _recording = null;
            _replyStatus =
                'Không nhận được giọng nói (${error.errorMsg}). Kiểm tra micro đầu vào rồi thử lại.';
          });
      };
      _speech.statusListener = (status) {
        if (mounted &&
            session == _speechSession &&
            (status == 'done' || status == 'notListening')) {
          setState(() {
            _recording = null;
            _replyStatus = heard
                ? 'Đã nhận giọng nói. Bạn có thể sửa rồi bấm gửi.'
                : 'Chưa nghe được lời nói. Kiểm tra micro và thử lại.';
          });
        }
      };
      if (!mounted || session != _speechSession) return;
      if (!ready) throw const FormatException('Micro chưa sẵn sàng.');
      await _selectWindowsMicrophone();
      if (!mounted || session != _speechSession) return;
      setState(() {
        _recording = -1;
        _replyStatus = 'Đang nghe…';
        _error = '';
      });
      await _speech.listen(
        localeId:
            (_lines.lastOrNull?['languageCode'] ?? _languageCode) as String,
        listenFor: const Duration(seconds: 60),
        pauseFor: const Duration(seconds: 4),
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          listenMode: stt.ListenMode.dictation,
          cancelOnError: true,
        ),
        onResult: (result) {
          if (mounted && session == _speechSession) {
            final words = result.recognizedWords.trim();
            if (words.isEmpty) return;
            heard = true;
            final text = original.isEmpty ? words : '$original $words';
            _reply.value = TextEditingValue(
              text: text,
              selection: TextSelection.collapsed(offset: text.length),
            );
            setState(
              () => _replyStatus = result.finalResult
                  ? 'Đã nhận giọng nói. Bạn có thể sửa rồi bấm gửi.'
                  : 'Đang nghe…',
            );
          }
        },
      );
    } catch (_) {
      if (mounted && session == _speechSession)
        setState(() {
          _recording = null;
          _replyStatus =
              'Không mở được nhận diện giọng nói. Kiểm tra quyền micro và ngôn ngữ nhận diện trên máy.';
        });
    }
  }

  Future<void> _import() async {
    final controller = TextEditingController();
    String message = '';
    try {
      await showAppDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, update) => AppAlertDialog(
            title: const AppText('Import script'),
            content: SizedBox(
              width: 460,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: controller,
                    minLines: 5,
                    maxLines: 10,
                    decoration: const InputDecoration(
                      hintText: 'Dán JSON chứa messages…',
                    ),
                  ),
                  if (message.isNotEmpty) AppText(message),
                ],
              ),
            ),
            actions: [
              AppTextButton(
                onPressed: () async {
                  final data = await Clipboard.getData(Clipboard.kTextPlain);
                  if (dialogContext.mounted) controller.text = data?.text ?? '';
                },
                child: const Text('Dán'),
              ),
              AppTextButton(
                onPressed: () async {
                  final file = await FilePicker.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: ['json'],
                    withData: true,
                  );
                  if (!dialogContext.mounted || file == null) return;
                  try {
                    final bytes = file.files.single.bytes;
                    if (bytes != null) controller.text = utf8.decode(bytes);
                  } catch (_) {
                    update(() => message = 'Không đọc được file JSON.');
                  }
                },
                child: const Text('Chọn file'),
              ),
              AppTextButton(
                onPressed: () {
                  try {
                    _apply(controller.text);
                    Navigator.pop(dialogContext);
                  } catch (_) {
                    update(
                      () => message =
                          'JSON không hợp lệ. Cần mảng messages với text.',
                    );
                  }
                },
                child: const Text('Áp dụng'),
              ),
            ],
          ),
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  Future<void> _listen(int index) async {
    if (_recording != null) {
      await _speech.stop();
      if (mounted) setState(() => _recording = null);
      return;
    }
    await _stopPlayback();
    if (!mounted) return;
    final session = ++_speechSession;
    setState(() => _recording = index);
    try {
      final ready = await _speech.initialize(
        onError: (_) {
          if (mounted)
            setState(() {
              _recording = null;
              _error =
                  'Không nhận được giọng nói. Kiểm tra quyền micro và ngôn ngữ.';
            });
        },
        onStatus: (status) {
          if (mounted && (status == 'done' || status == 'notListening'))
            setState(() => _recording = null);
        },
      );
      if (!mounted) return;
      if (!ready) {
        setState(() {
          _recording = null;
          _error =
              'Thiết bị chưa hỗ trợ nhận giọng nói hoặc chưa cấp quyền micro.';
        });
        return;
      }
      await _selectWindowsMicrophone();
      if (!mounted || session != _speechSession) return;
      await _speech.listen(
        localeId: _lines[index]['languageCode'] as String,
        listenFor: const Duration(seconds: 60),
        onResult: (result) {
          if (mounted && session == _speechSession && index < _lines.length)
            setState(
              () => _lines[index]['transcript'] = result.recognizedWords,
            );
        },
      );
    } catch (_) {
      if (mounted)
        setState(() {
          _recording = null;
          _error = 'Không khởi động được micro.';
        });
    }
  }

  Future<void> _practice(Map<String, dynamic> line) async {
    _speechSession++;
    await _stopPlayback();
    await _speech.stop();
    if (!mounted) return;
    setState(() => _recording = null);
    final language = line['languageCode'] as String;
    void updateWords(List<SpeechWordScore> words) {
      if (!mounted || !_lines.contains(line)) return;
      setState(() => line['wordScores'] = words);
    }

    var passed = false;
    void onPassed(double score) {
      if (passed || !mounted || !_lines.contains(line)) return;
      passed = true;
      Navigator.of(context, rootNavigator: true).pop();
    }

    if ((Platform.isIOS || Platform.isAndroid || Platform.isWindows) &&
        LocalSpeechRepository.supports(language)) {
      await showReadingPractice(
        context,
        line['text'] as String,
        languageCode: language,
        onPassed: onPassed,
        title: 'Trả lời',
        onAssessed: (score) => updateWords(score.words),
      );
    } else {
      await showAppDialog<void>(
        context: context,
        builder: (_) => PronunciationOverlay(
          targetText: line['text'] as String,
          subText: line['vietnamese'] as String,
          languageCode: language,
          onPassed: onPassed,
          title: 'Trả lời',
          onWordsAssessed: updateWords,
        ),
      );
    }
    if (passed && mounted && !_busy && !_savingDialogue) {
      final index = _lines.indexOf(line);
      if (index >= 0) {
        final next = _lines
            .skip(index + 1)
            .where((item) => item['user'] != true)
            .firstOrNull;
        if (next != null) unawaited(_speak(next));
      }
    }
  }

  Widget _answerText(Map<String, dynamic> line) {
    final words = (line['wordScores'] as List<SpeechWordScore>?) ?? [];
    final text = line['text'] as String;
    var cursor = 0;
    final spans = <TextSpan>[];
    for (final word in words) {
      if (word.word.isEmpty || word.error.toLowerCase() == 'insertion')
        continue;
      final match = text.toLowerCase().indexOf(word.word.toLowerCase(), cursor);
      if (match < 0) continue;
      if (match > cursor)
        spans.add(TextSpan(text: text.substring(cursor, match)));
      final unread = word.error.toLowerCase() == 'omission';
      spans.add(
        TextSpan(
          text: text.substring(match, match + word.word.length),
          style: TextStyle(
            color: unread
                ? Colors.grey
                : word.accuracy > 73
                ? const Color(0xFF168445)
                : Colors.red,
          ),
        ),
      );
      cursor = match + word.word.length;
    }
    if (cursor < text.length) spans.add(TextSpan(text: text.substring(cursor)));
    return Text.rich(
      TextSpan(
        style: const TextStyle(fontSize: 16, color: Colors.grey),
        children: spans,
      ),
    );
  }

  Widget _select<T>(
    String label,
    T? value,
    List<DropdownMenuItem<T>> items,
    ValueChanged<T?> changed,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: StudipheDropdownButtonFormField<T>(
      key: ValueKey('$label:$value'),
      liquidGlass: AppAppearance.liquidGlass,
      value: value,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: items,
      onChanged: changed,
    ),
  );
  Widget _panel(Widget child) => AppSurface(
    glassSurface: true,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AiUiColors.of(context).panel,
      borderRadius: BorderRadius.circular(20),
    ),
    child: child,
  );
  @override
  Widget build(BuildContext context) {
    return appScaffold(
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
                      'LUYỆN NÓI',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  StudipheIconButton(
                    liquidGlass: AppAppearance.liquidGlass,
                    tooltip: 'Hội thoại đã lưu',
                    onPressed: _savingDialogue || _busy ? null : _openLibrary,
                    icon: const AppIcon(Icons.folder_open_outlined),
                  ),
                  StudipheIconButton(
                    liquidGlass: AppAppearance.liquidGlass,
                    tooltip: 'Cài đặt luyện nói',
                    onPressed: _savingDialogue || _busy
                        ? null
                        : () => setState(() => _settings = !_settings),
                    icon: const AppIcon(Icons.tune_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : ListView(
                      controller: _conversationScroll,
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
                      children: [
                        if (_settings)
                          _panel(
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                StudipheTabBar(
                                  selectedIndex: [
                                    'course',
                                    'topic',
                                    'tense',
                                  ].indexOf(_source),
                                  labels: const ['Học phần', 'Chủ đề', 'Thì'],
                                  enabled: !_busy && !_savingDialogue,
                                  onSelected: (i) => setState(
                                    () => _source = [
                                      'course',
                                      'topic',
                                      'tense',
                                    ][i],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                if (_source != 'topic')
                                  _select<int>(
                                    'Học phần',
                                    _courseId,
                                    _courses
                                        .map(
                                          (c) => AppDropdownMenuItem(
                                            value: c.id,
                                            child: AppText(
                                              c.title,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),
                                        )
                                        .toList(),
                                    (v) => setState(() {
                                      _courseId = v;
                                    }),
                                  ),
                                if (_source == 'topic')
                                  Theme(
                                    data: AppUi.theme(
                                      context,
                                      AiUiColors.of(context),
                                    ),
                                    child: Padding(
                                      padding: const EdgeInsets.only(
                                        bottom: 12,
                                      ),
                                      child: TextField(
                                        controller: _topic,
                                        style: TextStyle(
                                          color: AiUiColors.of(context).text,
                                        ),
                                        decoration: const InputDecoration(
                                          labelText: 'Chủ đề',
                                          contentPadding: EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 14,
                                          ),
                                          hintText:
                                              'Đặt món, hỏi đường, phỏng vấn…',
                                        ),
                                      ),
                                    ),
                                  ),
                                if (_source == 'tense')
                                  _select<String>(
                                    'Thì / ngữ pháp',
                                    _tense,
                                    _tenses
                                        .map(
                                          (x) => AppDropdownMenuItem(
                                            value: x,
                                            child: AppText(x),
                                          ),
                                        )
                                        .toList(),
                                    (v) => setState(() => _tense = v!),
                                  ),
                                if (_source != 'topic')
                                  _SpeakingSwitchRow(
                                    label: 'Ngôn ngữ riêng',
                                    value: _customLanguage,
                                    onChanged: (v) => setState(() {
                                      _customLanguage = v;
                                    }),
                                  ),
                                if (_customLanguage || _source == 'topic')
                                  _select<String>(
                                    'Ngôn ngữ',
                                    _language,
                                    _languages.entries
                                        .map(
                                          (e) => AppDropdownMenuItem(
                                            value: e.key,
                                            child: AppText(e.value),
                                          ),
                                        )
                                        .toList(),
                                    (v) => setState(() {
                                      _language = v!;
                                    }),
                                  ),
                                _buildVoiceSettingsButton(),
                                if (!kIsWeb && Platform.isWindows)
                                  _microphonePicker(),
                                _select<String>(
                                  'Độ khó',
                                  _difficulty,
                                  ['Cơ bản', 'Khó', 'Nâng cao']
                                      .map(
                                        (x) => AppDropdownMenuItem(
                                          value: x,
                                          child: AppText(x),
                                        ),
                                      )
                                      .toList(),
                                  (v) => setState(() => _difficulty = v!),
                                ),
                                _select<String>(
                                  'Chế độ',
                                  _adaptive
                                      ? 'adaptive'
                                      : _free
                                      ? 'free'
                                      : 'guided',
                                  const [
                                    AppDropdownMenuItem(
                                      value: 'guided',
                                      child: AppText('Theo mẫu'),
                                    ),
                                    AppDropdownMenuItem(
                                      value: 'free',
                                      child: AppText('Nói tự do'),
                                    ),
                                    AppDropdownMenuItem(
                                      value: 'adaptive',
                                      child: AppText('Hội thoại ứng biến'),
                                    ),
                                  ],
                                  (v) => setState(() {
                                    _adaptive = v == 'adaptive';
                                    _free = v == 'free';
                                  }),
                                ),
                                AppStartQuizButton(
                                  onPressed: _busy || _savingDialogue
                                      ? null
                                      : _generate,
                                  icon: _busy
                                      ? const SizedBox(
                                          width: 18,
                                          height: 18,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                      : aiProviderIcon(
                                          size: 18,
                                          color: Colors.white,
                                        ),
                                  label: Text(
                                    _busy ? 'Đang tạo…' : 'Tạo hội thoại',
                                  ),
                                ),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    AppTextButton(
                                      onPressed: _busy || _savingDialogue
                                          ? null
                                          : _import,
                                      child: const Text('Nhập script'),
                                    ),
                                    AppTextButton(
                                      onPressed: _busy
                                          ? null
                                          : () async {
                                              try {
                                                final prompt = await _prompt();
                                                await Clipboard.setData(
                                                  ClipboardData(text: prompt),
                                                );
                                                if (mounted)
                                                  ScaffoldMessenger.of(
                                                    context,
                                                  ).showSnackBar(
                                                    const SnackBar(
                                                      content: Text(
                                                        'Đã chép prompt',
                                                      ),
                                                    ),
                                                  );
                                              } catch (e) {
                                                if (mounted)
                                                  setState(
                                                    () => _error = e.toString(),
                                                  );
                                              }
                                            },
                                      child: const Text('Chép prompt'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        if (_error.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: AppText(_error),
                          ),
                        if (_audioStatus.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: AppText(
                              _audioStatus,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        if (_lines.isNotEmpty) const SizedBox(height: 16),
                        if (_lines.isNotEmpty)
                          AppText(
                            _title,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        if (_lines.isNotEmpty) const SizedBox(height: 10),
                        if (_lines.isNotEmpty)
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              AppElevatedButton.icon(
                                onPressed:
                                    _busy ||
                                        _savingDialogue ||
                                        _savedDialogueId != null
                                    ? null
                                    : _saveDialogue,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppUi.primary,
                                  foregroundColor: Colors.white,
                                  disabledBackgroundColor: AppUi.primary
                                      .withValues(alpha: .55),
                                  disabledForegroundColor: Colors.white
                                      .withValues(alpha: .85),
                                  minimumSize: const Size(0, 38),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  textStyle: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                icon: Icon(
                                  _savedDialogueId == null
                                      ? Icons.save_outlined
                                      : Icons.check_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  _savingDialogue
                                      ? 'Đang lưu…'
                                      : _savedDialogueId != null
                                      ? 'Đã lưu'
                                      : 'Lưu',
                                ),
                              ),
                              Semantics(
                                toggled: _vietnamese,
                                child: SizedBox(
                                  width: 42,
                                  height: 38,
                                  child: StudipheIconButton(
                                    liquidGlass: AppAppearance.liquidGlass,
                                    tooltip: _vietnamese
                                        ? 'Ẩn tiếng Việt'
                                        : 'Hiện tiếng Việt',
                                    onPressed: () => setState(
                                      () => _vietnamese = !_vietnamese,
                                    ),
                                    color: _vietnamese
                                        ? AppUi.primary
                                        : AiUiColors.of(context).text,
                                    icon: Icon(
                                      _vietnamese
                                          ? Icons.visibility_off_outlined
                                          : Icons.visibility_outlined,
                                      size: 20,
                                    ),
                                  ),
                                ),
                              ),
                              AppOutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  minimumSize: const Size(0, 38),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                  ),
                                  side: BorderSide.none,
                                  textStyle: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                onPressed: _busy || _savingDialogue
                                    ? null
                                    : () {
                                        _speechSession++;
                                        _speech.cancel();
                                        unawaited(_stopPlayback());
                                        setState(() {
                                          _recording = null;
                                          for (final line in _lines) {
                                            line['transcript'] = '';
                                            line['showHint'] = false;
                                            line.remove('wordScores');
                                          }
                                        });
                                      },
                                icon: const Icon(
                                  Icons.restart_alt_rounded,
                                  size: 18,
                                ),
                                label: const Text('Luyện lại'),
                              ),
                            ],
                          ),
                        ..._lines.asMap().entries.map((entry) {
                          final i = entry.key, line = entry.value;
                          final user = line['user'] == true;
                          final hidden =
                              user &&
                              _free &&
                              !_liveDialogue &&
                              line['showHint'] != true;
                          return Padding(
                            padding: EdgeInsets.only(
                              top: 12,
                              left: user ? 24 : 0,
                              right: user ? 0 : 24,
                            ),
                            child: _panel(
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppText(
                                    user ? 'Bạn' : 'AI',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  if (user && !_free && !_liveDialogue)
                                    _answerText(line)
                                  else
                                    AppText(
                                      hidden
                                          ? 'Trả lời bằng lời của bạn.'
                                          : line['text'] as String,
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  if (_vietnamese && !hidden) ...[
                                    const SizedBox(height: 8),
                                    AppText(line['vietnamese'] as String),
                                    AppText(
                                      line['pronunciation'] as String,
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                  if ((line['transcript'] as String).isNotEmpty)
                                    AppText(
                                      'Bạn đã nói: ${line['transcript']}',
                                    ),
                                  Wrap(
                                    spacing: 4,
                                    children: [
                                      if (!hidden)
                                        StudipheIconButton(
                                          liquidGlass:
                                              AppAppearance.liquidGlass,
                                          tooltip:
                                              _playingIndex == i ||
                                                  _audioLoadingIndex == i
                                              ? 'Dừng nghe'
                                              : 'Nghe mẫu',
                                          onPressed: () => _speak(line),
                                          icon: _audioLoadingIndex == i
                                              ? const SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2,
                                                      ),
                                                )
                                              : Icon(
                                                  _playingIndex == i
                                                      ? Icons.stop_rounded
                                                      : Icons
                                                            .volume_up_outlined,
                                                ),
                                        ),
                                      if (user && !_free && !_liveDialogue)
                                        AppTextButton.icon(
                                          onPressed: () => _practice(line),
                                          icon: const Icon(Icons.mic_rounded),
                                          label: const Text('Trả lời'),
                                        ),
                                      if (user && _free && !_liveDialogue)
                                        AppTextButton.icon(
                                          onPressed:
                                              _recording != null &&
                                                  _recording != i
                                              ? null
                                              : () => _listen(i),
                                          icon: Icon(
                                            _recording == i
                                                ? Icons.stop_rounded
                                                : Icons.mic_rounded,
                                          ),
                                          label: Text(
                                            _recording == i
                                                ? 'Dừng'
                                                : 'Nói trả lời',
                                          ),
                                        ),
                                      if (user && _free && !_liveDialogue)
                                        AppTextButton(
                                          onPressed: () => setState(
                                            () => line['showHint'] = hidden,
                                          ),
                                          child: Text(
                                            hidden ? 'Xem gợi ý' : 'Ẩn gợi ý',
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                        if (_liveDialogue && _busy)
                          Padding(
                            padding: const EdgeInsets.only(top: 12, right: 24),
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: _panel(const _SpeakingTypingDots()),
                            ),
                          ),
                        if (_liveDialogue &&
                            !_busy &&
                            (_lines.isEmpty || _lines.last['user'] == true))
                          Align(
                            alignment: Alignment.centerLeft,
                            child: AppTextButton.icon(
                              onPressed: _savingDialogue
                                  ? null
                                  : _nextAdaptiveTurn,
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Thử lại'),
                            ),
                          ),
                        if (_liveDialogue &&
                            _lines.isNotEmpty &&
                            _lines.last['user'] != true)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: _panel(
                              Theme(
                                data: AppUi.theme(
                                  context,
                                  AiUiColors.of(context),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _reply,
                                        enabled: !_busy && !_savingDialogue,
                                        minLines: 1,
                                        maxLines: 4,
                                        decoration: const InputDecoration(
                                          hintText: 'Câu trả lời của bạn…',
                                        ),
                                      ),
                                    ),
                                    StudipheIconButton(
                                      liquidGlass: AppAppearance.liquidGlass,
                                      tooltip: _recording == -1
                                          ? 'Dừng ghi âm'
                                          : 'Nói trả lời',
                                      onPressed: _busy || _savingDialogue
                                          ? null
                                          : _listenReply,
                                      icon: Icon(
                                        _recording == -1
                                            ? Icons.stop_rounded
                                            : Icons.mic_rounded,
                                      ),
                                    ),
                                    StudipheIconButton(
                                      liquidGlass: AppAppearance.liquidGlass,
                                      tooltip: 'Gửi câu trả lời',
                                      color: AppUi.primary,
                                      onPressed: _busy || _savingDialogue
                                          ? null
                                          : _sendReply,
                                      icon: const Icon(Icons.send_rounded),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        if (_liveDialogue &&
                            !_settings &&
                            !kIsWeb &&
                            Platform.isWindows)
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: _microphonePicker(),
                          ),
                        if (_replyStatus.isNotEmpty &&
                            (!kIsWeb && Platform.isWindows || _liveDialogue))
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: AppText(
                              _replyStatus,
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpeakingTypingDots extends StatefulWidget {
  const _SpeakingTypingDots();
  @override
  State<_SpeakingTypingDots> createState() => _SpeakingTypingDotsState();
}

class _SpeakingTypingDotsState extends State<_SpeakingTypingDots>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.stop();
    } else {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'AI đang chuẩn bị câu thoại và âm thanh',
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(3, (index) {
          final phase = (_controller.value - index * .16) % 1;
          final lift = MediaQuery.disableAnimationsOf(context)
              ? 0.0
              : math.sin(phase * math.pi * 2).clamp(0.0, 1.0);
          return Transform.translate(
            offset: Offset(0, -4 * lift),
            child: Container(
              width: 7,
              height: 7,
              margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 5),
              decoration: BoxDecoration(
                color: AiUiColors.of(
                  context,
                ).text.withValues(alpha: .4 + .6 * lift),
                shape: BoxShape.circle,
              ),
            ),
          );
        }),
      ),
    ),
  );
}
