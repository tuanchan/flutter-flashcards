part of flutterflashcard_main;

class _ImageShutterButton extends StatelessWidget {
  final VoidCallback? onTap;
  final bool busy;
  const _ImageShutterButton({required this.onTap, this.busy = false});
  @override
  Widget build(BuildContext context) => Tooltip(
    message: busy ? 'Đang xử lý ảnh' : 'Chụp ảnh',
    child: Semantics(
      button: true,
      enabled: onTap != null,
      child: AppPrimaryActionButton(
        onPressed: onTap,
        width: 66,
        height: 66,
        padding: EdgeInsets.zero,
        child: busy
            ? const SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: Colors.white,
                ),
              )
            : const Icon(
                Icons.camera_alt_rounded,
                color: Colors.white,
                size: 28,
              ),
      ),
    ),
  );
}

class ImageVocabularyDetection {
  final String term;
  final String pronunciation;
  final String meaningVi;
  final double xMin;
  final double yMin;
  final double xMax;
  final double yMax;
  final double labelX;
  final double labelY;

  const ImageVocabularyDetection({
    required this.term,
    required this.pronunciation,
    required this.meaningVi,
    required this.xMin,
    required this.yMin,
    required this.xMax,
    required this.yMax,
    required this.labelX,
    required this.labelY,
  });

  factory ImageVocabularyDetection.fromJson(
    Map<String, dynamic> json,
    int index,
  ) {
    double number(Object? value, double fallback) {
      final parsed = value is num
          ? value.toDouble()
          : double.tryParse(value?.toString() ?? '');
      if (parsed == null) return fallback;
      return parsed > 1 ? parsed / 1000 : parsed;
    }

    final fallbackTop = 0.08 + (index % 8) * 0.105;
    var xMin = 0.06;
    var yMin = fallbackTop;
    var xMax = 0.34;
    var yMax = math.min(0.96, fallbackTop + 0.08);
    var labelX = index.isEven ? 0.04 : 0.62;
    var labelY = fallbackTop;
    final box = json['box'] ?? json['boundingBox'] ?? json['bounding_box'];
    if (box is List && box.length >= 4) {
      // Gemini vision uses [yMin, xMin, yMax, xMax], normalized to 0..1000.
      yMin = number(box[0], yMin);
      xMin = number(box[1], xMin);
      yMax = number(box[2], yMax);
      xMax = number(box[3], xMax);
    } else if (box is Map) {
      xMin = number(box['xMin'] ?? box['left'], xMin);
      yMin = number(box['yMin'] ?? box['top'], yMin);
      xMax = number(box['xMax'] ?? box['right'], xMax);
      yMax = number(box['yMax'] ?? box['bottom'], yMax);
    }
    final labelPoint =
        json['labelPoint'] ?? json['label_point'] ?? json['labelAnchor'];
    if (labelPoint is List && labelPoint.length >= 2) {
      labelY = number(labelPoint[0], labelY);
      labelX = number(labelPoint[1], labelX);
    } else if (labelPoint is Map) {
      labelX = number(labelPoint['x'] ?? labelPoint['left'], labelX);
      labelY = number(labelPoint['y'] ?? labelPoint['top'], labelY);
    }
    xMin = xMin.clamp(0.0, 0.98).toDouble();
    yMin = yMin.clamp(0.0, 0.98).toDouble();
    xMax = xMax.clamp(xMin + 0.01, 1.0).toDouble();
    yMax = yMax.clamp(yMin + 0.01, 1.0).toDouble();
    labelX = labelX.clamp(0.01, 0.99).toDouble();
    labelY = labelY.clamp(0.01, 0.99).toDouble();
    return ImageVocabularyDetection(
      term:
          (json['term'] ?? json['word'] ?? json['text'])?.toString().trim() ??
          '',
      pronunciation:
          (json['pronunciation'] ?? json['pinyin'] ?? json['romanization'])
              ?.toString()
              .trim() ??
          '',
      meaningVi:
          (json['meaningVi'] ?? json['meaning_vi'] ?? json['meaning'])
              ?.toString()
              .trim() ??
          '',
      xMin: xMin,
      yMin: yMin,
      xMax: xMax,
      yMax: yMax,
      labelX: labelX,
      labelY: labelY,
    );
  }

  factory ImageVocabularyDetection.fromStoredJson(Map<String, dynamic> json) {
    double value(String key) =>
        (json[key] as num?)?.toDouble() ??
        double.tryParse(json[key]?.toString() ?? '') ??
        0;
    return ImageVocabularyDetection(
      term: json['term']?.toString() ?? '',
      pronunciation: json['pronunciation']?.toString() ?? '',
      meaningVi: json['meaningVi']?.toString() ?? '',
      xMin: value('xMin'),
      yMin: value('yMin'),
      xMax: value('xMax'),
      yMax: value('yMax'),
      labelX: value('labelX'),
      labelY: value('labelY'),
    );
  }

  Map<String, Object?> toJson() => {
    'term': term,
    'pronunciation': pronunciation,
    'meaningVi': meaningVi,
    'xMin': xMin,
    'yMin': yMin,
    'xMax': xMax,
    'yMax': yMax,
    'labelX': labelX,
    'labelY': labelY,
  };
}

class _ImageAnnotationPlacement {
  final ImageVocabularyDetection item;
  final Rect target;
  final Rect panel;

  const _ImageAnnotationPlacement({
    required this.item,
    required this.target,
    required this.panel,
  });
}

class ImageLearningEntry {
  final String id;
  final String displayName;
  final String originalPath;
  final String annotatedPath;
  final String languageCode;
  final String languageName;
  final DateTime createdAt;
  final List<ImageVocabularyDetection> vocabulary;

  const ImageLearningEntry({
    required this.id,
    required this.displayName,
    required this.originalPath,
    required this.annotatedPath,
    required this.languageCode,
    required this.languageName,
    required this.createdAt,
    required this.vocabulary,
  });

  factory ImageLearningEntry.fromJson(Map<String, dynamic> json) {
    final rawItems = json['vocabulary'];
    return ImageLearningEntry(
      id: json['id']?.toString() ?? '',
      displayName: json['displayName']?.toString().trim().isNotEmpty == true
          ? json['displayName'].toString().trim()
          : 'Ảnh học ${json['id']?.toString() ?? ''}',
      originalPath: json['originalPath']?.toString() ?? '',
      annotatedPath: json['annotatedPath']?.toString() ?? '',
      languageCode: json['languageCode']?.toString() ?? 'und',
      languageName: json['languageName']?.toString() ?? 'Đa ngôn ngữ',
      createdAt:
          DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      vocabulary: rawItems is List
          ? rawItems
                .whereType<Map>()
                .map(
                  (item) => ImageVocabularyDetection.fromStoredJson(
                    Map<String, dynamic>.from(item),
                  ),
                )
                .toList()
          : const [],
    );
  }

  Map<String, Object?> toJson() => {
    'id': id,
    'displayName': displayName,
    'originalPath': originalPath,
    'annotatedPath': annotatedPath,
    'languageCode': languageCode,
    'languageName': languageName,
    'createdAt': createdAt.toIso8601String(),
    'vocabulary': vocabulary.map((item) => item.toJson()).toList(),
  };

  ImageLearningEntry copyWith({String? displayName}) {
    return ImageLearningEntry(
      id: id,
      displayName: displayName ?? this.displayName,
      originalPath: originalPath,
      annotatedPath: annotatedPath,
      languageCode: languageCode,
      languageName: languageName,
      createdAt: createdAt,
      vocabulary: vocabulary,
    );
  }
}

class _PickedLearningImage {
  final Uint8List bytes;
  final String name;
  final String mimeType;

  const _PickedLearningImage({
    required this.bytes,
    required this.name,
    required this.mimeType,
  });
}

class _ImageCourseImportChoice {
  final bool createNew;
  final String title;
  final int? courseId;
  final int? topicId;

  const _ImageCourseImportChoice({
    required this.createNew,
    required this.title,
    required this.courseId,
    required this.topicId,
  });
}

class _ImageLanguageOption {
  final String code;
  final String name;
  final String instruction;

  const _ImageLanguageOption(this.code, this.name, this.instruction);
}

class _ImageVisionModelOption {
  final String id;
  final String name;
  final String description;

  const _ImageVisionModelOption(this.id, this.name, this.description);
}

class _ImageLearningSettingsChoice {
  final String languageCode;
  final String visionModel;
  final bool beautifulImage;

  const _ImageLearningSettingsChoice({
    required this.languageCode,
    required this.visionModel,
    required this.beautifulImage,
  });
}

class ImageLearningRepository {
  ImageLearningRepository._();

  static Future<Directory> _directory() async {
    final documents = await getApplicationDocumentsDirectory();
    final directory = Directory(p.join(documents.path, 'image_learning'));
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }
    return directory;
  }

  static Future<File> _manifest() async {
    final directory = await _directory();
    return File(p.join(directory.path, 'manifest.json'));
  }

  static Future<List<ImageLearningEntry>> load() async {
    try {
      final manifest = await _manifest();
      if (!await manifest.exists()) return [];
      final decoded = jsonDecode(await manifest.readAsString());
      if (decoded is! List) return [];
      final entries = decoded
          .whereType<Map>()
          .map(
            (row) =>
                ImageLearningEntry.fromJson(Map<String, dynamic>.from(row)),
          )
          .where((entry) => File(entry.annotatedPath).existsSync())
          .toList();
      entries.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return entries;
    } catch (error) {
      debugPrint('LOAD IMAGE LEARNING LIBRARY ERROR: $error');
      return [];
    }
  }

  static Future<void> _writeManifest(List<ImageLearningEntry> entries) async {
    final manifest = await _manifest();
    await manifest.writeAsString(
      const JsonEncoder.withIndent(
        '  ',
      ).convert(entries.map((entry) => entry.toJson()).toList()),
      flush: true,
    );
  }

  static Future<ImageLearningEntry> save({
    required Uint8List originalBytes,
    required Uint8List annotatedBytes,
    required String originalExtension,
    required String languageCode,
    required String languageName,
    required List<ImageVocabularyDetection> vocabulary,
    required String displayName,
  }) async {
    final directory = await _directory();
    final now = DateTime.now();
    final id = now.microsecondsSinceEpoch.toString();
    final safeExtension = originalExtension.toLowerCase().replaceAll('.', '');
    final originalPath = p.join(
      directory.path,
      '${id}_original.${safeExtension.isEmpty ? 'jpg' : safeExtension}',
    );
    final annotatedPath = p.join(directory.path, '${id}_annotated.png');
    await File(originalPath).writeAsBytes(originalBytes, flush: true);
    await File(annotatedPath).writeAsBytes(annotatedBytes, flush: true);

    final entry = ImageLearningEntry(
      id: id,
      displayName: displayName,
      originalPath: originalPath,
      annotatedPath: annotatedPath,
      languageCode: languageCode,
      languageName: languageName,
      createdAt: now,
      vocabulary: vocabulary,
    );
    final entries = await load();
    entries.insert(0, entry);
    await _writeManifest(entries);
    return entry;
  }

  static Future<void> update(List<ImageLearningEntry> entries) {
    return _writeManifest(entries);
  }

  static Future<void> delete(
    ImageLearningEntry target,
    List<ImageLearningEntry> remaining,
  ) async {
    for (final path in [target.originalPath, target.annotatedPath]) {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    }
    await _writeManifest(remaining);
  }
}

class ImageLearningPage extends StatefulWidget {
  const ImageLearningPage({super.key});

  @override
  State<ImageLearningPage> createState() => _ImageLearningPageState();
}

class _ImageLearningPageState extends State<ImageLearningPage>
    with WidgetsBindingObserver {
  static Color get _bg =>
      AppAppearance.dark ? Colors.black : Colors.transparent;
  static Color get _panel => AiUiColors(AppAppearance.dark).panel;
  static Color get _panel2 => AiUiColors(AppAppearance.dark).panel2;
  static Color get _border => AiUiColors(AppAppearance.dark).border;
  static Color get _text => AiUiColors(AppAppearance.dark).text;
  static Color get _muted => AiUiColors(AppAppearance.dark).muted;
  static const Color _blue = Color(0xff4f6dff);
  static const Color _yellow = Color(0xffffcf33);
  static const String _defaultVisionModel = 'gemini-3.1-flash-lite';
  static const String _languageSettingKey = 'imageLearning.languageCode';
  static const String _visionModelSettingKey = 'imageLearning.visionModel';
  static const String _generationModeSettingKey =
      'imageLearning.generationMode';
  static const List<String> _annotationFontFallback = [
    'Segoe UI',
    'Microsoft YaHei',
    'Microsoft JhengHei',
    'Yu Gothic',
    'Meiryo',
    'Malgun Gothic',
    'Arial Unicode MS',
  ];
  static const List<_ImageLanguageOption> _languages = [
    _ImageLanguageOption(
      'zh-CN',
      'Tiếng Trung giản thể',
      'Dùng chữ Hán giản thể và pinyin có dấu.',
    ),
    _ImageLanguageOption(
      'zh-TW',
      'Tiếng Trung phồn thể',
      'Dùng chữ Hán phồn thể và pinyin có dấu.',
    ),
    _ImageLanguageOption(
      'en-US',
      'Tiếng Anh',
      'Dùng tiếng Anh và phiên âm IPA dễ đọc.',
    ),
    _ImageLanguageOption(
      'ja-JP',
      'Tiếng Nhật',
      'Dùng chữ Nhật và kana/romaji.',
    ),
    _ImageLanguageOption('ko-KR', 'Tiếng Hàn', 'Dùng Hangul và romanization.'),
    _ImageLanguageOption(
      'vi-VN',
      'Tiếng Việt',
      'Dùng tiếng Việt và cách đọc tự nhiên.',
    ),
    _ImageLanguageOption(
      'fr-FR',
      'Tiếng Pháp',
      'Dùng tiếng Pháp và phiên âm/cách đọc.',
    ),
    _ImageLanguageOption(
      'de-DE',
      'Tiếng Đức',
      'Dùng tiếng Đức và phiên âm/cách đọc.',
    ),
    _ImageLanguageOption(
      'es-ES',
      'Tiếng Tây Ban Nha',
      'Dùng tiếng Tây Ban Nha và phiên âm/cách đọc.',
    ),
    _ImageLanguageOption(
      'th-TH',
      'Tiếng Thái',
      'Dùng chữ Thái và romanization.',
    ),
  ];
  static const List<_ImageVisionModelOption> _visionModels = [
    _ImageVisionModelOption(
      'gemini-3.1-flash-lite',
      'Gemini 3.1 Flash Lite',
      'Model cũ ổn định, dùng được với quota hiện tại của app.',
    ),
    _ImageVisionModelOption(
      'gemini-3.1-flash-lite-image',
      'Nano Banana 2 Lite',
      'Nhanh và tiết kiệm nhất, phù hợp nhận diện ảnh số lượng lớn.',
    ),
    _ImageVisionModelOption(
      'gemini-3.1-flash-image',
      'Nano Banana 2',
      'Cân bằng tốc độ và chất lượng, linh hoạt cho hầu hết tác vụ.',
    ),
    _ImageVisionModelOption(
      'gemini-3-pro-image',
      'Nano Banana Pro',
      'Chất lượng cao cho ảnh và yêu cầu nhận diện phức tạp.',
    ),
    _ImageVisionModelOption(
      'gemini-2.5-flash-image',
      'Nano Banana',
      'Model hình ảnh thế hệ 2.5, nhanh và ổn định.',
    ),
  ];

  final PageController _pageController = PageController(viewportFraction: 0.91);
  final ScrollController _thumbnailScrollController = ScrollController();
  List<ImageLearningEntry> _entries = [];
  CameraController? _cameraController;
  bool _loading = true;
  bool _processing = false;
  bool _capturing = false;
  _PickedLearningImage? _pendingImage;
  String _analysisError = '';
  int _cameraGeneration = 0;
  bool get _imageBusy => _processing || _capturing;
  bool _cameraInitializing = true;
  bool _showCamera = true;
  bool _showImageList = false;
  int _currentIndex = 0;
  double _imageDragDx = 0;
  double _imageDragDy = 0;
  double _imageDragStartLocalY = 0;
  double _imageDragHeight = 1;
  bool _isDraggingImage = false;
  String _status = '';
  String _cameraError = '';
  String _selectedLanguageCode = 'zh-CN';
  String _selectedVisionModel = _defaultVisionModel;
  bool _beautifulImage = false;

  ImageLearningEntry? get _currentEntry {
    if (_entries.isEmpty) return null;
    return _entries[_currentIndex.clamp(0, _entries.length - 1).toInt()];
  }

  _ImageLanguageOption get _selectedLanguage {
    return _languages.firstWhere(
      (item) => item.code == _selectedLanguageCode,
      orElse: () => _languages.first,
    );
  }

  _ImageVisionModelOption get _selectedVisionModelOption {
    return _visionModels.firstWhere(
      (item) => item.id == _selectedVisionModel,
      orElse: () =>
          _visionModels.firstWhere((item) => item.id == _defaultVisionModel),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadLibrary();
    _loadPreferences();
    _initializeCamera();
    AppAi.useChatGpt.addListener(_warmImageChatbox);
    WidgetsBinding.instance.addPostFrameCallback((_) => _warmImageChatbox());
  }

  void _warmImageChatbox() {
    if (mounted && _beautifulImage)
      _webImageStudioKey.currentState?.warmUp(AppAi.useChatGpt.value);
  }

  @override
  void dispose() {
    _cameraGeneration++;
    WidgetsBinding.instance.removeObserver(this);
    AppAi.useChatGpt.removeListener(_warmImageChatbox);
    _cameraController?.dispose();
    _pageController.dispose();
    _thumbnailScrollController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _cameraGeneration++;
      final controller = _cameraController;
      _cameraController = null;
      if (mounted) setState(() => _cameraInitializing = false);
      unawaited(controller?.dispose());
    } else if (state == AppLifecycleState.resumed &&
        _showCamera &&
        _pendingImage == null &&
        !_imageBusy) {
      unawaited(_initializeCamera());
    }
  }

  Future<void> _loadPreferences() async {
    final savedLanguage = await AppSettingsStore.getString(_languageSettingKey);
    final savedVisionModel = await AppSettingsStore.getString(
      _visionModelSettingKey,
    );
    if (!mounted) return;
    setState(() {
      // Always open the camera in API mode. A previous web/chatbox choice must
      // not turn taking a photo into a sign-in flow on the next visit.
      _beautifulImage = false;
      if (_languages.any((item) => item.code == savedLanguage)) {
        _selectedLanguageCode = savedLanguage!;
      }
      if (savedVisionModel?.trim().isNotEmpty == true) {
        _selectedVisionModel = savedVisionModel!;
      }
    });
  }

  Future<void> _initializeCamera() async {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
    if (_pendingImage != null || _imageBusy) return;
    if (_cameraInitializing && _cameraController != null) return;
    final generation = ++_cameraGeneration;
    if (mounted) {
      setState(() {
        _cameraInitializing = true;
        _cameraError = '';
      });
    }
    try {
      final cameras = await availableCameras();
      if (!mounted || generation != _cameraGeneration) return;
      if (cameras.isEmpty) {
        throw CameraException('NoCamera', 'Không tìm thấy camera');
      }
      final selected = cameras.firstWhere(
        (camera) => camera.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final previous = _cameraController;
      final controller = CameraController(
        selected,
        ResolutionPreset.high,
        enableAudio: false,
      );
      _cameraController = controller;
      await previous?.dispose();
      await controller.initialize();
      if (!mounted || generation != _cameraGeneration) {
        await controller.dispose();
        return;
      }
      setState(() {
        _cameraInitializing = false;
        _cameraError = '';
      });
    } catch (error) {
      debugPrint('IMAGE LEARNING CAMERA INIT ERROR: $error');
      if (!mounted || generation != _cameraGeneration) return;
      setState(() {
        _cameraInitializing = false;
        _cameraError =
            'Không mở được camera. Bạn vẫn có thể dùng nút Chọn ảnh.';
      });
    }
  }

  Future<void> _loadLibrary() async {
    final entries = await ImageLearningRepository.load();
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _currentIndex = 0;
      _loading = false;
    });
  }

  Future<void> _refreshImagePage() async {
    if (_cameraInitializing || _imageBusy) return;
    final id = _currentEntry?.id;
    final entries = await ImageLearningRepository.load();
    if (!mounted) return;
    setState(() {
      _entries = entries;
      final index = entries.indexWhere((entry) => entry.id == id);
      _currentIndex = index < 0 ? 0 : index;
    });
  }

  String _mimeTypeForName(String name) {
    final extension = p.extension(name).toLowerCase();
    switch (extension) {
      case '.png':
        return 'image/png';
      case '.webp':
        return 'image/webp';
      case '.heic':
      case '.heif':
        return 'image/heic';
      default:
        return 'image/jpeg';
    }
  }

  Future<_PickedLearningImage?> _pickFromFiles() async {
    final result = await FilePicker.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final picked = result.files.single;
    final bytes =
        picked.bytes ??
        (picked.path == null ? null : await File(picked.path!).readAsBytes());
    if (bytes == null) return null;
    return _PickedLearningImage(
      bytes: bytes,
      name: picked.name,
      mimeType: _mimeTypeForName(picked.name),
    );
  }

  Future<Uint8List> _analysisBytes(Uint8List original) async {
    final codec = await ui.instantiateImageCodec(original);
    final frame = await codec.getNextFrame();
    final image = frame.image;
    final originalWidth = image.width;
    final originalHeight = image.height;
    final maxSide = math.max(image.width, image.height);
    if (maxSide <= 1600) {
      image.dispose();
      codec.dispose();
      return original;
    }
    final scale = 1600 / maxSide;
    image.dispose();
    codec.dispose();
    final resizedCodec = await ui.instantiateImageCodec(
      original,
      targetWidth: math.max(1, (originalWidth * scale).round()).toInt(),
      targetHeight: math.max(1, (originalHeight * scale).round()).toInt(),
    );
    final resizedFrame = await resizedCodec.getNextFrame();
    final data = await resizedFrame.image.toByteData(
      format: ui.ImageByteFormat.png,
    );
    resizedFrame.image.dispose();
    resizedCodec.dispose();
    if (data == null) return original;
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  String _analysisPrompt() {
    final language = _selectedLanguage;
    return '''
Phân tích ảnh học tập, tự nhận diện các đồ vật chính rồi tạo dữ liệu ghi chú
theo phong cách scrapbook dễ thương.

Ngôn ngữ người dùng đã chọn: ${language.name} (${language.code}).
${language.instruction}

Mỗi đồ vật sẽ có nhãn nền than đậm mờ, không bo góc, chữ gồm đúng 3 dòng:
1. từ bằng ${language.name};
2. cách đọc chuẩn của từ đó;
3. nghĩa tiếng Việt ngắn, đúng chính tả.
Nghĩa tiếng Việt sẽ được hiển thị màu vàng. App sẽ tự vẽ mũi tên trắng chỉ
đúng vật thể.

Góc dưới phải sẽ có bảng từ vựng dạng sổ tay nền đen, liệt kê toàn bộ từ đã
gắn nhãn. App sẽ tự rải các nhãn và mũi tên. Chỉ tập trung nhận diện đúng vật
thể, chữ đúng chính tả và trả box sát vật thể.

Hãy chọn 8-12 vật thể rõ ràng, hữu ích nhất:
- term bắt buộc là tên vật thể bằng ${language.name}, không sao chép ngôn ngữ
  ngẫu nhiên đang xuất hiện trên ảnh;
- pronunciation là cách đọc chuẩn phù hợp với ${language.code};
- meaningVi luôn là nghĩa tiếng Việt tự nhiên;
- box là vùng sát vật thể theo [yMin, xMin, yMax, xMax];
- không cần quyết định vị trí nhãn hoặc vẽ mũi tên; app sẽ tự bố trí để tránh
  chồng lấn;

Tọa độ đều là số nguyên từ 0 đến 1000.
Chỉ trả JSON đúng cấu trúc:
{
  "languageCode": "${language.code}",
  "languageName": "${language.name}",
  "items": [
    {
      "term": "từ trong ngôn ngữ đích",
      "pronunciation": "cách đọc",
      "meaningVi": "nghĩa tiếng Việt",
      "box": [0, 0, 1000, 1000]
    }
  ]
}
Không thêm markdown, không giải thích ngoài JSON, không bịa vật thể.
''';
  }

  Map<String, dynamic> _decodeAnalysis(String raw) {
    var text = raw.trim();
    text = text.replaceFirst(RegExp(r'^```(?:json)?\s*'), '');
    text = text.replaceFirst(RegExp(r'\s*```$'), '');
    final start = text.indexOf('{');
    final end = text.lastIndexOf('}');
    if (start >= 0 && end > start) {
      text = text.substring(start, end + 1);
    }
    final decoded = jsonDecode(text);
    if (decoded is! Map) {
      throw FormatException('AI không trả về object JSON');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Future<Uint8List> _drawAnnotations(
    Uint8List original,
    List<ImageVocabularyDetection> items,
  ) async {
    final codec = await ui.instantiateImageCodec(original);
    final frame = await codec.getNextFrame();
    final source = frame.image;
    final longestSide = math.max(source.width, source.height);
    final outputScale = longestSide > 2400 ? 2400 / longestSide : 1.0;
    final outputWidth = math
        .max(1, (source.width * outputScale).round())
        .toInt();
    final outputHeight = math
        .max(1, (source.height * outputScale).round())
        .toInt();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawImageRect(
      source,
      Rect.fromLTWH(0, 0, source.width.toDouble(), source.height.toDouble()),
      Rect.fromLTWH(0, 0, outputWidth.toDouble(), outputHeight.toDouble()),
      Paint()..filterQuality = FilterQuality.high,
    );

    final width = outputWidth.toDouble();
    final height = outputHeight.toDouble();
    final baseFont = (width / 43).clamp(17.0, 38.0).toDouble();
    final linePaint = Paint()
      ..color = Colors.white.withOpacity(0.96)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.6, width / 390).toDouble()
      ..strokeCap = StrokeCap.round;
    final lineShadowPaint = Paint()
      ..color = Colors.black.withOpacity(0.56)
      ..style = PaintingStyle.stroke
      ..strokeWidth = linePaint.strokeWidth + math.max(2.0, width / 700)
      ..strokeCap = StrokeCap.round;
    final bubblePaint = Paint()..color = Color(0xb824272d);
    final bubbleBorder = Paint()
      ..color = Colors.white.withOpacity(0.96)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.2, width / 560).toDouble();

    final summaryWidth = math
        .min(width * 0.46, math.max(width * 0.34, baseFont * 15.0))
        .toDouble();
    final summaryHeight = math
        .min(
          height * 0.34,
          math.max(baseFont * 5.0, baseFont * (items.length * 0.82 + 2.3)),
        )
        .toDouble();
    final outerMargin = baseFont * 0.55;
    final summaryCandidates = <Rect>[
      Rect.fromLTWH(
        width - summaryWidth - outerMargin,
        height - summaryHeight - outerMargin,
        summaryWidth,
        summaryHeight,
      ),
      Rect.fromLTWH(
        outerMargin,
        height - summaryHeight - outerMargin,
        summaryWidth,
        summaryHeight,
      ),
      Rect.fromLTWH(
        width - summaryWidth - outerMargin,
        outerMargin,
        summaryWidth,
        summaryHeight,
      ),
      Rect.fromLTWH(outerMargin, outerMargin, summaryWidth, summaryHeight),
    ];
    var summaryRect = summaryCandidates.first;
    var bestSummaryScore = double.infinity;
    for (var index = 0; index < summaryCandidates.length; index++) {
      final candidate = summaryCandidates[index];
      var score = index * width * height * 0.0015;
      for (final item in items) {
        final target = Rect.fromLTRB(
          item.xMin * width,
          item.yMin * height,
          item.xMax * width,
          item.yMax * height,
        );
        if (candidate.overlaps(target)) {
          final overlap = candidate.intersect(target);
          score += overlap.width * overlap.height * 8;
        }
      }
      if (score < bestSummaryScore) {
        bestSummaryScore = score;
        summaryRect = candidate;
      }
    }
    void drawSummary() {
      canvas.drawRect(summaryRect, bubblePaint);
      canvas.drawRect(summaryRect, bubbleBorder);
      final summaryTitle = TextPainter(
        text: TextSpan(
          text: 'TỪ VỰNG HÔM NAY · ${_selectedLanguage.name}',
          style: TextStyle(
            color: _yellow,
            fontSize: baseFont * 0.68,
            fontWeight: FontWeight.w900,
            fontFamilyFallback: _annotationFontFallback,
          ),
        ),
        maxLines: 1,
        ellipsis: '…',
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: summaryWidth - baseFont);
      summaryTitle.paint(
        canvas,
        Offset(
          summaryRect.left + baseFont * 0.5,
          summaryRect.top + baseFont * 0.5,
        ),
      );
      final rowsTop = summaryRect.top + baseFont * 1.45;
      final availableRowsHeight =
          summaryRect.bottom - rowsTop - baseFont * 0.35;
      final rowHeight = availableRowsHeight / math.max(1, items.length);
      final summaryFont = math
          .min(baseFont * 0.58, rowHeight * 0.7)
          .clamp(8.0, 19.0)
          .toDouble();
      for (var index = 0; index < items.length; index++) {
        final item = items[index];
        final row = TextPainter(
          text: TextSpan(
            children: [
              TextSpan(
                text: '${index + 1}. ${item.term}',
                style: TextStyle(color: Colors.white),
              ),
              if (item.pronunciation.isNotEmpty)
                TextSpan(
                  text: '  ${item.pronunciation}',
                  style: TextStyle(color: Color(0xffd7deeb)),
                ),
              TextSpan(
                text: '  ${item.meaningVi}',
                style: TextStyle(color: Color(0xffffdf54)),
              ),
            ],
            style: TextStyle(
              fontSize: summaryFont,
              fontWeight: FontWeight.w700,
              fontFamilyFallback: _annotationFontFallback,
            ),
          ),
          maxLines: 1,
          ellipsis: '…',
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: summaryWidth - baseFont);
        row.paint(
          canvas,
          Offset(
            summaryRect.left + baseFont * 0.5,
            rowsTop + index * rowHeight,
          ),
        );
      }
      for (var ring = 0; ring < 6; ring++) {
        final center = Offset(
          summaryRect.left + baseFont * (0.8 + ring * 1.05),
          summaryRect.top,
        );
        canvas.drawCircle(center, baseFont * 0.17, bubbleBorder);
      }
    }

    void drawStar(Offset center, double radius, Color color) {
      final path = Path();
      for (var point = 0; point < 10; point++) {
        final angle = -math.pi / 2 + point * math.pi / 5;
        final pointRadius = point.isEven ? radius : radius * 0.45;
        final offset = Offset(
          center.dx + math.cos(angle) * pointRadius,
          center.dy + math.sin(angle) * pointRadius,
        );
        if (point == 0) {
          path.moveTo(offset.dx, offset.dy);
        } else {
          path.lineTo(offset.dx, offset.dy);
        }
      }
      path.close();
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(path, bubbleBorder);
    }

    void drawHeart(Offset center, double size) {
      final path = Path()
        ..moveTo(center.dx, center.dy + size * 0.45)
        ..cubicTo(
          center.dx - size,
          center.dy - size * 0.12,
          center.dx - size * 0.52,
          center.dy - size,
          center.dx,
          center.dy - size * 0.42,
        )
        ..cubicTo(
          center.dx + size * 0.52,
          center.dy - size,
          center.dx + size,
          center.dy - size * 0.12,
          center.dx,
          center.dy + size * 0.45,
        )
        ..close();
      canvas.drawPath(path, Paint()..color = Color(0xffff91b8));
      canvas.drawPath(path, bubbleBorder);
    }

    void drawMusicNote(Offset center, double size) {
      final notePaint = Paint()
        ..color = Color(0xffa9b8ff)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(2.0, size * 0.18)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(center.dx, center.dy - size),
        Offset(center.dx, center.dy + size * 0.42),
        notePaint,
      );
      canvas.drawLine(
        Offset(center.dx, center.dy - size),
        Offset(center.dx + size * 0.72, center.dy - size * 0.72),
        notePaint,
      );
      canvas.drawCircle(
        Offset(center.dx - size * 0.25, center.dy + size * 0.55),
        size * 0.32,
        Paint()..color = Color(0xffa9b8ff),
      );
    }

    drawStar(
      Offset(width - baseFont * 1.1, baseFont * 1.2),
      baseFont * 0.65,
      Color(0xffffdb66),
    );
    drawHeart(
      Offset(width - baseFont * 1.35, height - baseFont * 1.2),
      baseFont * 0.65,
    );
    drawMusicNote(
      Offset(baseFont * 1.05, height - baseFont * 1.3),
      baseFont * 0.68,
    );

    final imageBounds = Rect.fromLTWH(0, 0, width, height);
    final targets = <MapEntry<ImageVocabularyDetection, Rect>>[];
    for (final item in items) {
      final target = Rect.fromLTRB(
        item.xMin * width,
        item.yMin * height,
        item.xMax * width,
        item.yMax * height,
      ).intersect(imageBounds);
      if (target.width > 0 && target.height > 0) {
        targets.add(MapEntry(item, target));
      }
    }
    targets.sort((a, b) => a.value.center.dy.compareTo(b.value.center.dy));

    // Gemini chỉ nhận diện vật thể. App tự rải panel bằng một seed ổn định,
    // sau đó loại mọi vị trí va vào panel, vật thể, bảng tổng hợp hoặc mũi tên.
    final panelWidth = math
        .min(width * 0.33, math.max(width * 0.22, baseFont * 9.8))
        .toDouble();
    final preferredPanelHeight = baseFont * 3.35;
    final panelGap = baseFont * 0.62;
    Offset pointOnEdge(Rect rect, Offset towards) {
      final delta = towards - rect.center;
      if (delta.distanceSquared < 0.001) return rect.center;
      final halfWidth = math.max(0.5, rect.width / 2);
      final halfHeight = math.max(0.5, rect.height / 2);
      final scale =
          1 / math.max(delta.dx.abs() / halfWidth, delta.dy.abs() / halfHeight);
      return rect.center + delta * scale;
    }

    bool segmentTouchesRect(Offset start, Offset end, Rect rect) {
      final steps = math
          .max(8, ((end - start).distance / baseFont).ceil())
          .toInt();
      for (var step = 1; step < steps; step++) {
        final progress = step / steps;
        final point = Offset(
          start.dx + (end.dx - start.dx) * progress,
          start.dy + (end.dy - start.dy) * progress,
        );
        if (rect.contains(point)) return true;
      }
      return false;
    }

    double cross(Offset a, Offset b, Offset c) =>
        (b.dx - a.dx) * (c.dy - a.dy) - (b.dy - a.dy) * (c.dx - a.dx);
    bool segmentsCross(Offset a, Offset b, Offset c, Offset d) {
      final abC = cross(a, b, c);
      final abD = cross(a, b, d);
      final cdA = cross(c, d, a);
      final cdB = cross(c, d, b);
      return abC * abD < 0 && cdA * cdB < 0;
    }

    var seed = 17;
    for (final target in targets) {
      for (final unit in target.key.term.codeUnits) {
        seed = ((seed * 31) + unit) & 0x7fffffff;
      }
      seed = ((seed * 31) + (target.value.center.dx * 10).round()) & 0x7fffffff;
      seed = ((seed * 31) + (target.value.center.dy * 10).round()) & 0x7fffffff;
    }
    final random = math.Random(seed);
    final shuffledTargets = List<MapEntry<ImageVocabularyDetection, Rect>>.from(
      targets,
    )..shuffle(random);
    final placements = <_ImageAnnotationPlacement>[];
    final leaderSegments = <List<Offset>>[];
    final safeLeft = outerMargin;
    final safeTop = outerMargin;
    final safeRight = width - outerMargin - panelWidth;
    final safeBottom = height - outerMargin - preferredPanelHeight;
    final localGap = baseFont * 1.1;

    Rect clampedPanel(double left, double top) {
      return Rect.fromLTWH(
        left.clamp(safeLeft, safeRight).toDouble(),
        top.clamp(safeTop, safeBottom).toDouble(),
        panelWidth,
        preferredPanelHeight,
      );
    }

    for (final targetEntry in shuffledTargets) {
      final target = targetEntry.value;
      final candidates = <Rect>[
        clampedPanel(
          target.left - panelWidth - localGap,
          target.center.dy - preferredPanelHeight / 2,
        ),
        clampedPanel(
          target.right + localGap,
          target.center.dy - preferredPanelHeight / 2,
        ),
        clampedPanel(
          target.center.dx - panelWidth / 2,
          target.top - preferredPanelHeight - localGap,
        ),
        clampedPanel(
          target.center.dx - panelWidth / 2,
          target.bottom + localGap,
        ),
        clampedPanel(
          target.left - panelWidth - localGap,
          target.top - preferredPanelHeight - localGap,
        ),
        clampedPanel(
          target.right + localGap,
          target.top - preferredPanelHeight - localGap,
        ),
        clampedPanel(
          target.left - panelWidth - localGap,
          target.bottom + localGap,
        ),
        clampedPanel(target.right + localGap, target.bottom + localGap),
      ];
      for (var attempt = 0; attempt < 120; attempt++) {
        candidates.add(
          clampedPanel(
            safeLeft +
                random.nextDouble() * math.max(0.0, safeRight - safeLeft),
            safeTop + random.nextDouble() * math.max(0.0, safeBottom - safeTop),
          ),
        );
      }
      const gridColumns = 8;
      const gridRows = 14;
      for (var row = 0; row <= gridRows; row++) {
        for (var column = 0; column <= gridColumns; column++) {
          candidates.add(
            clampedPanel(
              safeLeft + (safeRight - safeLeft) * column / gridColumns,
              safeTop + (safeBottom - safeTop) * row / gridRows,
            ),
          );
        }
      }

      Rect? bestPanel;
      var bestScore = double.infinity;
      for (final candidate in candidates) {
        var score =
            (candidate.center - target.center).distance * 0.03 +
            random.nextDouble() * baseFont * 0.9;
        if (candidate.inflate(panelGap).overlaps(summaryRect)) {
          score += 1000000000;
        }
        for (final placed in placements) {
          if (candidate.inflate(panelGap).overlaps(placed.panel)) {
            score += 1000000000;
          } else {
            final distance = (candidate.center - placed.panel.center).distance;
            if (distance < panelWidth * 1.35) {
              score += (panelWidth * 1.35 - distance) * 8;
            }
          }
        }
        for (final otherTarget in targets) {
          final paddedTarget = otherTarget.value.inflate(baseFont * 0.08);
          if (candidate.overlaps(paddedTarget)) {
            final overlap = candidate.intersect(paddedTarget);
            final overlapRatio =
                overlap.width *
                overlap.height /
                (candidate.width * candidate.height);
            score += 16000 + overlapRatio * 90000;
          }
        }

        final leaderStart = pointOnEdge(candidate, target.center);
        final leaderEnd = pointOnEdge(target, candidate.center);
        if (segmentTouchesRect(
          leaderStart,
          leaderEnd,
          summaryRect.inflate(panelGap * 0.2),
        )) {
          score += 500000000;
        }
        for (final placed in placements) {
          if (segmentTouchesRect(
            leaderStart,
            leaderEnd,
            placed.panel.inflate(panelGap * 0.25),
          )) {
            score += 400000000;
          }
        }
        for (final segment in leaderSegments) {
          if (segmentTouchesRect(
            segment[0],
            segment[1],
            candidate.inflate(panelGap * 0.25),
          )) {
            score += 400000000;
          }
          if (segmentsCross(leaderStart, leaderEnd, segment[0], segment[1])) {
            score += 18000;
          }
        }
        for (final otherTarget in targets) {
          if (identical(otherTarget, targetEntry)) continue;
          if (segmentTouchesRect(
            leaderStart,
            leaderEnd,
            otherTarget.value.inflate(baseFont * 0.1),
          )) {
            score += 26000;
          }
        }
        if (score < bestScore) {
          bestScore = score;
          bestPanel = candidate;
        }
      }
      if (bestPanel == null || bestScore >= 400000000) continue;
      final placement = _ImageAnnotationPlacement(
        item: targetEntry.key,
        target: target,
        panel: bestPanel,
      );
      placements.add(placement);
      leaderSegments.add([
        pointOnEdge(bestPanel, target.center),
        pointOnEdge(target, bestPanel.center),
      ]);
    }

    // Dùng đường thẳng đã được kiểm tra va chạm ở bước đặt panel. Nhờ vậy
    // đường thực tế trùng với đường đã giữ chỗ và không chui qua panel khác.
    for (final placement in placements) {
      final startPoint = pointOnEdge(placement.panel, placement.target.center);
      final targetPoint = pointOnEdge(placement.target, placement.panel.center);
      canvas.drawLine(startPoint, targetPoint, lineShadowPaint);
      canvas.drawLine(startPoint, targetPoint, linePaint);

      final arrowAngle = math.atan2(
        targetPoint.dy - startPoint.dy,
        targetPoint.dx - startPoint.dx,
      );
      final arrowSize = baseFont * 0.5;
      final arrowLeft = Offset(
        targetPoint.dx - arrowSize * math.cos(arrowAngle - math.pi / 5),
        targetPoint.dy - arrowSize * math.sin(arrowAngle - math.pi / 5),
      );
      final arrowRight = Offset(
        targetPoint.dx - arrowSize * math.cos(arrowAngle + math.pi / 5),
        targetPoint.dy - arrowSize * math.sin(arrowAngle + math.pi / 5),
      );
      canvas.drawLine(targetPoint, arrowLeft, lineShadowPaint);
      canvas.drawLine(targetPoint, arrowRight, lineShadowPaint);
      canvas.drawLine(targetPoint, arrowLeft, linePaint);
      canvas.drawLine(targetPoint, arrowRight, linePaint);
    }

    for (final placement in placements) {
      final panel = placement.panel;
      canvas.drawRect(panel, bubblePaint);
      canvas.drawRect(panel, bubbleBorder);
      canvas.save();
      canvas.clipRect(panel);
      final contentScale = (panel.height / preferredPanelHeight)
          .clamp(0.55, 1.0)
          .toDouble();

      void drawText(
        String text,
        double top,
        Color color,
        double fontSize,
        FontWeight weight,
      ) {
        if (text.trim().isEmpty) return;
        final painter = TextPainter(
          text: TextSpan(
            text: text,
            style: TextStyle(
              color: color,
              fontSize: fontSize * contentScale,
              fontWeight: weight,
              height: 1.05,
              fontFamilyFallback: _annotationFontFallback,
            ),
          ),
          maxLines: 1,
          ellipsis: '…',
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: panel.width - baseFont);
        painter.paint(
          canvas,
          Offset(panel.left + baseFont * 0.5, panel.top + top * contentScale),
        );
      }

      drawText(
        placement.item.term,
        baseFont * 0.34,
        Colors.white,
        baseFont,
        FontWeight.w800,
      );
      drawText(
        placement.item.pronunciation,
        baseFont * 1.35,
        Color(0xffd7deeb),
        baseFont * 0.72,
        FontWeight.w600,
      );
      drawText(
        placement.item.meaningVi,
        baseFont * 2.18,
        Color(0xffffdf54),
        baseFont * 0.78,
        FontWeight.w700,
      );
      canvas.restore();
    }
    drawSummary();

    final picture = recorder.endRecording();
    final output = await picture.toImage(outputWidth, outputHeight);
    final data = await output.toByteData(format: ui.ImageByteFormat.png);
    output.dispose();
    picture.dispose();
    source.dispose();
    codec.dispose();
    if (data == null) {
      throw Exception('Không thể tạo ảnh chú thích');
    }
    return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
  }

  String _displayNameForPicked(_PickedLearningImage picked) {
    final raw = p.basenameWithoutExtension(picked.name).trim();
    if (raw.isNotEmpty && !raw.startsWith('camera_')) return raw;
    final now = DateTime.now();
    String two(int value) => value.toString().padLeft(2, '0');
    return 'Ảnh ${two(now.day)}-${two(now.month)}-${now.year} '
        '${two(now.hour)}-${two(now.minute)}';
  }

  Future<void> _captureAndAnalyze() async {
    if (_imageBusy) return;
    final controller = _cameraController;
    if (controller == null || !controller.value.isInitialized) {
      await _initializeCamera();
      if (mounted && !(_cameraController?.value.isInitialized ?? false)) {
        showAppToast(context, 'Camera chưa sẵn sàng, hãy chọn ảnh có sẵn');
      }
      return;
    }
    setState(() {
      _capturing = true;
      _analysisError = '';
      _status = 'Đang chụp ảnh...';
    });
    try {
      final captured = await controller.takePicture();
      final bytes = await captured.readAsBytes();
      if (!mounted) return;
      await _analyzePicked(
        _PickedLearningImage(
          bytes: bytes,
          name: 'camera_${DateTime.now().microsecondsSinceEpoch}.jpg',
          mimeType: _mimeTypeForName(captured.name),
        ),
      );
    } catch (error) {
      if (mounted) showAppToast(context, 'Không chụp được ảnh: $error');
    } finally {
      if (mounted) {
        setState(() => _capturing = false);
        if (_showCamera && _pendingImage == null && _cameraController == null) {
          unawaited(_initializeCamera());
        }
      }
    }
  }

  Future<void> _chooseAndAnalyze() async {
    if (_imageBusy) return;
    setState(() {
      _capturing = true;
      _status = 'Đang chọn ảnh...';
    });
    try {
      final picked = await _pickFromFiles();
      if (picked != null && mounted) await _analyzePicked(picked);
    } catch (error) {
      if (mounted) showAppToast(context, 'Không đọc được ảnh: $error');
    } finally {
      if (mounted) {
        setState(() => _capturing = false);
        if (_showCamera && _pendingImage == null && _cameraController == null) {
          unawaited(_initializeCamera());
        }
      }
    }
  }

  Future<void> _stopCamera() async {
    _cameraGeneration++;
    final controller = _cameraController;
    if (mounted)
      setState(() {
        _cameraController = null;
        _cameraInitializing = false;
      });
    // Remove CameraPreview's listener before disposing the controller.
    await WidgetsBinding.instance.endOfFrame;
    try {
      await controller?.dispose();
    } catch (error) {
      debugPrint('IMAGE LEARNING CAMERA DISPOSE ERROR: $error');
    }
  }

  void _retakePhoto() {
    if (_imageBusy) return;
    setState(() {
      _pendingImage = null;
      _analysisError = '';
      _showCamera = true;
      _showImageList = false;
    });
    unawaited(_initializeCamera());
  }

  Future<String> _analyzeWithSelectedModel(
    Uint8List bytes,
    String mimeType,
  ) async {
    try {
      return await GeminiFlashLiteClient.analyzeImage(
        _analysisPrompt(),
        imageBytes: bytes,
        mimeType: mimeType,
        modelOverride: _selectedVisionModel,
      );
    } catch (error) {
      final message = error.toString().toLowerCase();
      final modelUnavailable =
          message.contains('no longer available') ||
          message.contains('not found') ||
          message.contains('model') && message.contains('available');
      final quotaExceeded =
          message.contains('quota') ||
          message.contains('resource_exhausted') ||
          message.contains('billing') ||
          message.contains('429');
      if (!modelUnavailable && !quotaExceeded) rethrow;
      debugPrint('SELECTED IMAGE MODEL FAILED, FALL BACK: $error');
      final fallbackModel = _selectedVisionModel == _defaultVisionModel
          ? GeminiFlashLiteClient.defaultModel
          : _defaultVisionModel;
      if (mounted) {
        setState(() {
          _status = quotaExceeded
              ? 'Model đã chọn hết quota, đang thử model ổn định...'
              : 'Model đã chọn không khả dụng, đang thử model ổn định...';
        });
      }
      final result = await GeminiFlashLiteClient.analyzeImage(
        _analysisPrompt(),
        imageBytes: bytes,
        mimeType: mimeType,
        modelOverride: fallbackModel,
      );
      if (fallbackModel == _defaultVisionModel &&
          _selectedVisionModel != _defaultVisionModel) {
        if (mounted) {
          setState(() => _selectedVisionModel = _defaultVisionModel);
        }
        await AppSettingsStore.setString(
          _visionModelSettingKey,
          _defaultVisionModel,
        );
      }
      return result;
    }
  }

  Future<String> _analyzeWithChatFallback(
    Uint8List bytes,
    String mimeType,
  ) async {
    try {
      final response = await _analyzeWithSelectedModel(bytes, mimeType);
      final data = _decodeAnalysis(response);
      if (data['items'] is! List || (data['items'] as List).isEmpty) {
        throw const FormatException('AI chưa trả về từ vựng trong ảnh.');
      }
      return response;
    } catch (_) {
      if (!mounted) rethrow;
      setState(() => _status = 'Đang mở Gemini để nhận diện ảnh...');
      final studio = _webImageStudioKey.currentState;
      if (studio == null) rethrow;
      return utf8.decode(
        await studio.generate(
          gpt: false,
          source: bytes,
          language: _selectedLanguage.name,
          vocabulary: const [],
          analysisPrompt: _analysisPrompt(),
          showWebsite: true,
          onStatus: (message) {
            if (mounted) setState(() => _status = message);
          },
        ),
      );
    }
  }

  String _friendlyImageAnalysisError(Object error) {
    if (_beautifulImage && AppAi.useChatGpt.value)
      return error is FormatException
          ? error.message
          : 'ChatGPT: ${error.toString()}';
    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    final normalized = raw.toLowerCase();
    if (normalized.contains('high demand') ||
        normalized.contains('overloaded') ||
        normalized.contains('503') ||
        normalized.contains('temporarily unavailable')) {
      return 'Model Gemini phân tích ảnh đang quá tải. Hãy thử lại sau hoặc đổi model. '
          'Chế độ Ảnh nhanh đang dùng API để nhận diện ảnh.';
    }
    if (normalized.contains('quota') ||
        normalized.contains('resource_exhausted') ||
        normalized.contains('billing') ||
        normalized.contains('429')) {
      return 'Gemini đã hết quota. Hãy đổi API key trong Cài đặt chung '
          'hoặc kiểm tra billing/quota của project.';
    }
    if (normalized.contains('api key') ||
        normalized.contains('api_key_invalid') ||
        normalized.contains('permission denied') ||
        normalized.contains('permission_denied')) {
      return 'API key Gemini không hợp lệ hoặc chưa có quyền dùng model này. '
          'Hãy kiểm tra lại key trong Cài đặt chung.';
    }
    if (normalized.contains('not found') ||
        normalized.contains('no longer available') ||
        normalized.contains('model') && normalized.contains('available')) {
      return 'Model Gemini đã chọn hiện không khả dụng. '
          'Hãy chọn model khác trong Cài đặt học ảnh.';
    }
    return 'Phân tích ảnh thất bại: $raw';
  }

  Future<void> _analyzePicked(_PickedLearningImage picked) async {
    if (_processing) return;
    if (!mounted) return;

    setState(() {
      _processing = true;
      _pendingImage = picked;
      _analysisError = '';
      _showCamera = true;
      _showImageList = false;
      _status = 'Đang đọc ảnh và nhận diện vật thể...';
    });
    final beautifulImage = _beautifulImage;
    final useGpt = beautifulImage && AppAi.useChatGpt.value;
    final timer = Stopwatch()..start();
    try {
      await _stopCamera();
      if (!mounted) return;
      final analysisBytes = await _analysisBytes(picked.bytes);
      final response = beautifulImage
          ? utf8.decode(
              await _webImageStudioKey.currentState!.generate(
                gpt: useGpt,
                source: analysisBytes,
                language: _selectedLanguage.name,
                vocabulary: const [],
                analysisPrompt: _analysisPrompt(),
                onStatus: (message) {
                  if (mounted) setState(() => _status = message);
                },
              ),
            )
          : await _analyzeWithChatFallback(
              analysisBytes,
              analysisBytes.length == picked.bytes.length
                  ? picked.mimeType
                  : 'image/png',
            );
      if (!mounted) return;
      debugPrint(
        'IMAGE_LEARNING analysis_ms=${timer.elapsedMilliseconds} provider=${useGpt ? 'gpt' : 'gemini'} mode=${beautifulImage ? 'beautiful' : 'fast'}',
      );
      setState(
        () => _status = beautifulImage
            ? 'Đang tạo ảnh đẹp qua chatbox, sẽ lâu hơn...'
            : 'Đang vẽ chú thích bằng logic...',
      );
      final decoded = _decodeAnalysis(response);
      final rawItems = decoded['items'];
      if (rawItems is! List) {
        throw FormatException('AI không trả về danh sách từ vựng');
      }
      final vocabulary = rawItems
          .whereType<Map>()
          .toList()
          .asMap()
          .entries
          .map(
            (entry) => ImageVocabularyDetection.fromJson(
              Map<String, dynamic>.from(entry.value),
              entry.key,
            ),
          )
          .where((item) => item.term.isNotEmpty && item.meaningVi.isNotEmpty)
          .take(12)
          .toList();
      if (vocabulary.isEmpty) {
        throw FormatException('Không nhận diện được từ vựng trong ảnh');
      }
      final renderStarted = timer.elapsedMilliseconds;
      final annotated = beautifulImage
          ? await _webImageStudioKey.currentState!.generate(
              gpt: useGpt,
              source: analysisBytes,
              language: _selectedLanguage.name,
              onStatus: (message) {
                if (mounted) setState(() => _status = message);
              },
              vocabulary: [
                for (final item in vocabulary)
                  {
                    'term': item.term,
                    'pronunciation': item.pronunciation,
                    'meaningVi': item.meaningVi,
                  },
              ],
            )
          : await _drawAnnotations(picked.bytes, vocabulary);
      debugPrint(
        'IMAGE_LEARNING annotation_ms=${timer.elapsedMilliseconds - renderStarted} total_ms=${timer.elapsedMilliseconds}',
      );
      final saved = await ImageLearningRepository.save(
        originalBytes: picked.bytes,
        annotatedBytes: annotated,
        originalExtension: p.extension(picked.name),
        languageCode: _selectedLanguage.code,
        languageName: _selectedLanguage.name,
        vocabulary: vocabulary,
        displayName: _displayNameForPicked(picked),
      );
      if (!mounted) return;
      setState(() {
        _entries.insert(0, saved);
        _currentIndex = 0;
        _showCamera = false;
        _showImageList = false;
        _pendingImage = null;
        _status = '';
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _pageController.hasClients) {
          _pageController.animateToPage(
            0,
            duration: Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
          );
        }
      });
      showAppToast(
        context,
        '\u0110\u00e3 l\u01b0u \u1ea3nh t\u1ea1o m\u1edbi v\u00e0 ${vocabulary.length} t\u1eeb v\u1ef1ng',
      );
    } catch (error) {
      if (!mounted) return;
      final message = _friendlyImageAnalysisError(error);
      setState(() => _analysisError = message);
      showAppToast(context, message);
    } finally {
      if (mounted) {
        setState(() {
          _processing = false;
          _status = '';
        });
      }
    }
  }

  Future<void> _saveAnnotatedImage(ImageLearningEntry entry) async {
    try {
      final bytes = await File(entry.annotatedPath).readAsBytes();
      final safeName = entry.displayName
          .replaceAll(RegExp(r'[<>:"/\\|?*]'), ' ')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      final fileName =
          '${safeName.isEmpty ? 'hoc_anh_${entry.id}' : safeName}.png';
      final target = await FilePicker.saveFile(
        dialogTitle: 'Lưu ảnh đã chú thích',
        fileName: fileName,
        type: FileType.custom,
        allowedExtensions: ['png'],
        bytes: bytes,
      );
      if (target == null || !mounted) return;
      final targetFile = File(target);
      if (!await targetFile.exists()) {
        await targetFile.writeAsBytes(bytes, flush: true);
      }
      final savedName = p.basenameWithoutExtension(target).trim();
      if (savedName.isNotEmpty) {
        final updated = entry.copyWith(displayName: savedName);
        final index = _entries.indexWhere((item) => item.id == entry.id);
        if (index >= 0) {
          _entries[index] = updated;
          await ImageLearningRepository.update(_entries);
          if (mounted) setState(() {});
        }
      }
      if (mounted)
        showAppToast(context, 'Đã lưu ảnh vào máy với tên $savedName');
    } catch (error) {
      if (mounted) showAppToast(context, 'Không lưu được ảnh: $error');
    }
  }

  Future<_ImageCourseImportChoice?> _showCourseImportDialog(
    ImageLearningEntry entry,
  ) async {
    final db = await AppDatabase.instance.database;
    final rows = await db.query(
      'courses',
      columns: ['id', 'title'],
      where: 'deletedAt IS NULL',
      orderBy: 'lower(title) ASC',
    );
    final topicRows = await db.query(
      'topics',
      columns: ['id', 'name'],
      where: 'deletedAt IS NULL',
      orderBy: 'lower(name) ASC',
    );
    if (!mounted) return null;
    final titleController = TextEditingController(
      text:
          'Học ảnh ${entry.createdAt.day.toString().padLeft(2, '0')}-${entry.createdAt.month.toString().padLeft(2, '0')}',
    );
    var createNew = true;
    var courseSearchQuery = '';
    int? selectedCourseId = rows.isEmpty
        ? null
        : (rows.first['id'] as num?)?.toInt();
    int? selectedTopicId = topicRows.isEmpty
        ? null
        : (topicRows.first['id'] as num?)?.toInt();
    final result = await showAppDialog<_ImageCourseImportChoice>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final normalizedCourseQuery = courseSearchQuery
                .trim()
                .toLowerCase();
            final filteredCourseRows = normalizedCourseQuery.isEmpty
                ? rows
                : rows.where((row) {
                    final title = row['title']?.toString().toLowerCase() ?? '';
                    return title.contains(normalizedCourseQuery);
                  }).toList();

            Widget modeTab({
              required bool value,
              required IconData icon,
              required String label,
            }) {
              final selected = createNew == value;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => setDialogState(() => createNew = value),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 160),
                    height: 52,
                    padding: EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: selected ? _blue : _panel2,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AppIcon(
                          selected ? Icons.check_rounded : icon,
                          size: 16,
                          color: selected ? Colors.white : _muted,
                        ),
                        SizedBox(width: 5),
                        Flexible(
                          child: AppText(
                            label,
                            maxLines: 2,
                            softWrap: true,
                            textAlign: TextAlign.center,
                            overflow: TextOverflow.visible,
                            style: TextStyle(
                              color: selected ? Colors.white : _muted,
                              fontSize: 12,
                              height: 1.15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return AppAlertDialog(
              backgroundColor: _panel,
              insetPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 22),
              titlePadding: EdgeInsets.fromLTRB(20, 18, 20, 12),
              contentPadding: EdgeInsets.fromLTRB(20, 0, 20, 8),
              actionsPadding: EdgeInsets.fromLTRB(12, 4, 12, 12),
              title: AppText(
                'Lưu từ vựng thành học phần',
                style: TextStyle(
                  color: _text,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              content: SizedBox(
                width: math
                    .min(420.0, MediaQuery.sizeOf(context).width - 72)
                    .toDouble(),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppSurface(
                        padding: EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: _panel2,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: _border),
                        ),
                        child: Row(
                          children: [
                            modeTab(
                              value: true,
                              icon: Icons.add_rounded,
                              label: 'Học phần mới',
                            ),
                            SizedBox(width: 3),
                            modeTab(
                              value: false,
                              icon: Icons.playlist_add_rounded,
                              label: 'Học phần có sẵn',
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: 16),
                      if (createNew) ...[
                        if (topicRows.isNotEmpty)
                          StudipheDropdownButtonFormField<int>(
                            liquidGlass: AppAppearance.liquidGlass,
                            initialValue: selectedTopicId,
                            isExpanded: true,
                            dropdownColor: AppAppearance.menuFill,
                            style: TextStyle(color: AppColors.text),
                            decoration: InputDecoration(
                              labelText: 'Chọn chủ đề',
                              labelStyle: TextStyle(color: _muted),
                              enabledBorder: OutlineInputBorder(
                                borderSide: BorderSide(color: _border),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(color: _blue),
                              ),
                            ),
                            items: topicRows.map((row) {
                              return AppDropdownMenuItem<int>(
                                value: (row['id'] as num).toInt(),
                                child: AppText(
                                  row['name']?.toString() ?? '',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (value) => selectedTopicId = value,
                          )
                        else
                          AppText(
                            'Chưa có chủ đề: app sẽ tạo chủ đề Học ảnh',
                            style: TextStyle(color: _muted, fontSize: 12),
                          ),
                        SizedBox(height: 12),
                        TextField(
                          controller: titleController,
                          style: TextStyle(color: AppColors.text),
                          decoration: InputDecoration(
                            labelText: 'Tên học phần',
                            labelStyle: TextStyle(color: _muted),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: _border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: _blue),
                            ),
                          ),
                        ),
                      ] else if (rows.isEmpty)
                        AppText(
                          'Chưa có học phần để thêm vào',
                          style: TextStyle(color: _muted),
                        )
                      else ...[
                        TextField(
                          style: TextStyle(color: AppColors.text),
                          textInputAction: TextInputAction.search,
                          onChanged: (value) {
                            final query = value.trim().toLowerCase();
                            final matches = query.isEmpty
                                ? rows
                                : rows.where((row) {
                                    final title =
                                        row['title']
                                            ?.toString()
                                            .toLowerCase() ??
                                        '';
                                    return title.contains(query);
                                  }).toList();
                            setDialogState(() {
                              courseSearchQuery = value;
                              final keepsSelection = matches.any(
                                (row) =>
                                    (row['id'] as num?)?.toInt() ==
                                    selectedCourseId,
                              );
                              if (!keepsSelection) {
                                selectedCourseId = matches.isEmpty
                                    ? null
                                    : (matches.first['id'] as num).toInt();
                              }
                            });
                          },
                          decoration: InputDecoration(
                            labelText: 'Tìm kiếm học phần',
                            hintText: 'Nhập tên học phần...',
                            labelStyle: TextStyle(color: _muted),
                            hintStyle: TextStyle(color: _muted),
                            prefixIcon: AppIcon(
                              Icons.search_rounded,
                              color: _muted,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: _border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderSide: BorderSide(color: _blue),
                            ),
                          ),
                        ),
                        SizedBox(height: 12),
                        if (filteredCourseRows.isEmpty)
                          AppText(
                            'Không tìm thấy học phần phù hợp',
                            style: TextStyle(color: _muted),
                          )
                        else
                          StudipheDropdownButtonFormField<int>(
                            liquidGlass: AppAppearance.liquidGlass,
                            key: ValueKey(
                              '$courseSearchQuery-$selectedCourseId',
                            ),
                            initialValue: selectedCourseId,
                            isExpanded: true,
                            dropdownColor: AppAppearance.menuFill,
                            style: TextStyle(color: AppColors.text),
                            decoration: InputDecoration(
                              labelText: 'Chọn học phần',
                              labelStyle: TextStyle(color: _muted),
                              enabledBorder: OutlineInputBorder(
                                borderSide: BorderSide(color: _border),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderSide: BorderSide(color: _blue),
                              ),
                            ),
                            items: filteredCourseRows.map((row) {
                              return AppDropdownMenuItem<int>(
                                value: (row['id'] as num).toInt(),
                                child: AppText(
                                  row['title']?.toString() ?? '',
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: (value) => selectedCourseId = value,
                          ),
                      ],
                      SizedBox(height: 12),
                      AppText(
                        '${entry.vocabulary.length} từ · ${entry.languageName}',
                        style: TextStyle(color: _muted),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                AppTextButton(
                  style: TextButton.styleFrom(foregroundColor: _blue),
                  onPressed: () => Navigator.pop(dialogContext),
                  child: AppText('Hủy'),
                ),
                AppFilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: _blue.withValues(alpha: 0.35),
                    disabledForegroundColor: Colors.white54,
                  ),
                  onPressed: (!createNew && selectedCourseId == null)
                      ? null
                      : () {
                          final title = titleController.text.trim();
                          if (createNew && title.isEmpty) return;
                          Navigator.pop(
                            dialogContext,
                            _ImageCourseImportChoice(
                              createNew: createNew,
                              title: title,
                              courseId: createNew ? null : selectedCourseId,
                              topicId: createNew ? selectedTopicId : null,
                            ),
                          );
                        },
                  child: AppText('Lưu từ vựng'),
                ),
              ],
            );
          },
        );
      },
    );
    titleController.dispose();
    return result;
  }

  Future<void> _importVocabulary(ImageLearningEntry entry) async {
    final choice = await _showCourseImportDialog(entry);
    if (choice == null || !mounted) return;
    try {
      final db = await AppDatabase.instance.database;
      final now = DateTime.now().toIso8601String();
      var inserted = 0;
      await db.transaction((txn) async {
        int courseId;
        if (choice.createNew) {
          final topicId =
              choice.topicId ??
              await AppDatabase.instance.ensureActiveTopicByName(
                txn,
                name: 'Học ảnh',
                now: now,
              );
          courseId = await txn.insert('courses', {
            'topicId': topicId,
            'title': choice.title,
            'description': 'Từ vựng nhận diện bằng AI từ ảnh',
            'languageName': entry.languageName,
            'languageCode': entry.languageCode,
            'cardCount': 0,
            'isFavorite': 0,
            'isArchived': 0,
            'createdAt': now,
            'updatedAt': now,
          });
        } else {
          courseId = choice.courseId!;
        }

        final existingRows = await txn.query(
          'cards',
          columns: ['term', 'definition'],
          where: 'courseId = ? AND deletedAt IS NULL',
          whereArgs: [courseId],
        );
        final identities = existingRows
            .map(
              (row) =>
                  '${normalizeText(row['term']?.toString() ?? '')}|${normalizeText(row['definition']?.toString() ?? '')}',
            )
            .toSet();
        final positionRows = await txn.rawQuery(
          'SELECT COALESCE(MAX(position), -1) AS maxPosition '
          'FROM cards WHERE courseId = ? AND deletedAt IS NULL',
          [courseId],
        );
        var position = _dbInt(positionRows.first['maxPosition']) + 1;
        for (final item in entry.vocabulary) {
          final identity =
              '${normalizeText(item.term)}|${normalizeText(item.meaningVi)}';
          if (identities.contains(identity)) continue;
          await txn.insert('cards', {
            'courseId': courseId,
            'term': item.term,
            'definition': item.meaningVi,
            'pronunciation': item.pronunciation,
            'rawText': '${item.term}\t${item.meaningVi}\t${item.pronunciation}',
            'inputFormat': 'image_ai',
            'note': 'Nhận diện từ ảnh bằng Gemini',
            'imagePath': entry.annotatedPath,
            'position': position++,
            'isFavorite': 0,
            'isHidden': 0,
            'createdAt': now,
            'updatedAt': now,
          });
          identities.add(identity);
          inserted++;
        }
        await txn.rawUpdate(
          '''
          UPDATE courses
          SET cardCount = (
                SELECT COUNT(*)
                FROM cards
                WHERE courseId = ?
                  AND deletedAt IS NULL
                  AND isHidden = 0
              ),
              updatedAt = ?
          WHERE id = ?
          ''',
          [courseId, now, courseId],
        );
      });
      if (SupabaseConfig.isLoggedIn) {
        unawaited(SupabaseSyncService.instance.syncPendingChanges());
      }
      if (!mounted) return;
      showAppToast(
        context,
        inserted == 0
            ? 'Các từ này đã có trong học phần'
            : 'Đã thêm $inserted từ vào học phần',
      );
    } catch (error) {
      if (mounted) showAppToast(context, 'Không lưu được học phần: $error');
    }
  }

  Future<void> _deleteEntry(ImageLearningEntry entry) async {
    final confirmed = await showAppDialog<bool>(
      context: context,
      builder: (context) => AppAlertDialog(
        backgroundColor: _panel,
        title: AppText('Xóa ảnh?', style: TextStyle(color: _text)),
        content: AppText(
          'Ảnh gốc, ảnh chú thích và danh sách từ của ảnh này sẽ bị xóa.',
          style: TextStyle(color: _muted),
        ),
        actions: [
          AppTextButton(
            onPressed: () => Navigator.pop(context, false),
            child: AppText('Hủy'),
          ),
          AppTextButton(
            onPressed: () => Navigator.pop(context, true),
            child: AppText('Xóa', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final remaining = _entries.where((item) => item.id != entry.id).toList();
    await ImageLearningRepository.delete(entry, remaining);
    if (!mounted) return;
    setState(() {
      _entries = remaining;
      _currentIndex = _entries.isEmpty
          ? 0
          : _currentIndex.clamp(0, _entries.length - 1).toInt();
      if (_entries.isEmpty) {
        _showCamera = true;
        _showImageList = false;
      }
    });
  }

  Widget _bottomActionIcon({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
    Color? color,
  }) {
    return Tooltip(
      message: tooltip,
      child: StudipheIconButton(
        liquidGlass: AppAppearance.liquidGlass,
        onPressed: onPressed,
        padding: EdgeInsets.all(8),
        constraints: BoxConstraints.tightFor(width: 40, height: 40),
        icon: AppIcon(
          icon,
          size: 23,
          color: onPressed == null
              ? _muted.withOpacity(0.45)
              : (color ?? _text),
        ),
      ),
    );
  }

  Future<void> _showZoomableImage(ImageLearningEntry entry) {
    return Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (zoomContext) {
          return appScaffold(
            backgroundColor: Colors.black,
            appBar: AppAppBar(
              backgroundColor: Color(0xee05070c),
              foregroundColor: Colors.white,
              title: AppText(
                entry.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                Padding(
                  padding: EdgeInsets.only(right: 14),
                  child: Center(
                    child: AppText(
                      '',
                      style: TextStyle(color: _muted, fontSize: 11),
                    ),
                  ),
                ),
              ],
            ),
            body: InteractiveViewer(
              minScale: 0.5,
              maxScale: 8,
              trackpadScrollCausesScale: true,
              boundaryMargin: EdgeInsets.all(180),
              clipBehavior: Clip.none,
              child: Center(
                child: Image.file(
                  File(entry.annotatedPath),
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => AppIcon(
                    Icons.broken_image_outlined,
                    color: _muted,
                    size: 58,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildImageCard(ImageLearningEntry entry, int index) {
    return AnimatedBuilder(
      animation: _pageController,
      builder: (context, child) {
        var page = _currentIndex.toDouble();
        if (_pageController.hasClients &&
            _pageController.position.haveDimensions) {
          page = _pageController.page ?? page;
        }
        final distance = (page - index).abs().clamp(0.0, 1.0).toDouble();
        final scale = 1 - distance * 0.055;
        final angle = (page - index).clamp(-1.0, 1.0).toDouble() * 0.018;
        return Transform.rotate(
          angle: angle,
          child: Transform.scale(scale: scale, child: child),
        );
      },
      child: GestureDetector(
        onTap: () => _showZoomableImage(entry),
        child: AppSurface(
          margin: EdgeInsets.symmetric(horizontal: 4, vertical: 9),
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: _border),
            boxShadow: [
              BoxShadow(
                color: Color(0x66000000),
                blurRadius: 20,
                offset: Offset(0, 9),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.file(
                  File(entry.annotatedPath),
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => Center(
                    child: AppIcon(Icons.broken_image_outlined, color: _muted),
                  ),
                ),
                Positioned(
                  top: 10,
                  left: 10,
                  child: AppSurface(
                    padding: EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(
                      color: Color(0xc9000000),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: AppText(
                      '${entry.languageName} · ${entry.vocabulary.length} từ',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 10,
                  right: 10,
                  child: AppSurface(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: Color(0xc9000000),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: AppIcon(
                      Icons.zoom_in_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVocabularyList(
    ImageLearningEntry entry, {
    double? height = 150,
    EdgeInsetsGeometry margin = const EdgeInsets.fromLTRB(16, 4, 16, 8),
  }) {
    return AppSurface(
      height: height,
      margin: margin,
      padding: EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: _panel,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border.withOpacity(0.7)),
      ),
      child: ListView.separated(
        itemCount: entry.vocabulary.length,
        separatorBuilder: (_, __) => SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = entry.vocabulary[index];
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppSurface(
                width: 24,
                height: 24,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: _blue, shape: BoxShape.circle),
                child: AppText(
                  '${index + 1}',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              SizedBox(width: 9),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      TextSpan(
                        text: item.term,
                        style: TextStyle(
                          color: _text,
                          fontWeight: FontWeight.w900,
                          fontFamilyFallback: _annotationFontFallback,
                        ),
                      ),
                      if (item.pronunciation.isNotEmpty)
                        TextSpan(
                          text: '  /${item.pronunciation}/',
                          style: TextStyle(
                            color: _muted,
                            fontFamilyFallback: _annotationFontFallback,
                          ),
                        ),
                      TextSpan(
                        text: '\n${item.meaningVi}',
                        style: TextStyle(
                          color: _yellow,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          fontFamilyFallback: _annotationFontFallback,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _showVocabularyPopup(ImageLearningEntry entry) {
    return showAppDialog<void>(
      context: context,
      barrierColor: Colors.black.withOpacity(0.68),
      builder: (dialogContext) {
        final media = MediaQuery.sizeOf(dialogContext);
        return AppDialog(
          backgroundColor: _panel,
          insetPadding: EdgeInsets.symmetric(horizontal: 18, vertical: 28),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: _border),
          ),
          child: SizedBox(
            width: math.min(480.0, media.width - 36).toDouble(),
            height: math.min(560.0, media.height - 56).toDouble(),
            child: Column(
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(18, 12, 8, 8),
                  child: Row(
                    children: [
                      AppIcon(Icons.style_rounded, color: _blue),
                      SizedBox(width: 9),
                      Expanded(
                        child: AppText(
                          '${entry.vocabulary.length} từ · ${entry.languageName}',
                          style: TextStyle(
                            color: _text,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      StudipheIconButton(
                        liquidGlass: AppAppearance.liquidGlass,
                        tooltip: 'Đóng',
                        onPressed: () => Navigator.pop(dialogContext),
                        icon: AppIcon(Icons.close_rounded, color: _muted),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 1),
                Expanded(
                  child: _buildVocabularyList(
                    entry,
                    height: null,
                    margin: EdgeInsets.all(12),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showImageSettings() async {
    var selectedLanguage = _selectedLanguageCode;
    var selectedModel = _selectedVisionModel;
    var beautifulImage = _beautifulImage;
    final result = await showAppDialog<_ImageLearningSettingsChoice>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            final selectedModelOption = _visionModels.firstWhere(
              (item) => item.id == selectedModel,
              orElse: () => _selectedVisionModelOption,
            );
            return AppAlertDialog(
              backgroundColor: _panel,
              title: AppText('Cài đặt học ảnh', style: TextStyle(color: _text)),
              content: SizedBox(
                width: 430,
                height: math.min(
                  560.0,
                  MediaQuery.sizeOf(context).height * 0.68,
                ),
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CheckboxListTile(
                        value: beautifulImage,
                        activeColor: _blue,
                        contentPadding: EdgeInsets.zero,
                        title: AppText(
                          'Tạo ảnh đẹp',
                          style: TextStyle(color: _text),
                        ),
                        subtitle: AppText(
                          'Tạo bằng chatbox, sẽ lâu hơn.',
                          style: TextStyle(color: _muted, fontSize: 12),
                        ),
                        onChanged: (_) =>
                            setDialogState(() => beautifulImage = true),
                      ),
                      CheckboxListTile(
                        value: !beautifulImage,
                        activeColor: _blue,
                        contentPadding: EdgeInsets.zero,
                        title: AppText(
                          'Tạo ảnh nhanh · API key',
                          style: TextStyle(color: _text),
                        ),
                        subtitle: AppText(
                          'Dùng Gemini API key trong Cài đặt chung, không cần đăng nhập chatbox.',
                          style: TextStyle(color: _muted, fontSize: 12),
                        ),
                        onChanged: (_) =>
                            setDialogState(() => beautifulImage = false),
                      ),
                      SizedBox(height: 12),
                      AppText(
                        'Model phân tích ảnh',
                        style: TextStyle(
                          color: _text,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 8),
                      if (beautifulImage && AppAi.useChatGpt.value)
                        AppText(
                          'ChatGPT dùng model đã chọn trong Cài đặt chung để nhận diện ảnh.',
                          style: TextStyle(color: _text),
                        ),
                      if (!beautifulImage || !AppAi.useChatGpt.value)
                        GeminiModelPicker(
                          value: selectedModel,
                          initialModels: _visionModels
                              .map((item) => item.id)
                              .toList(),
                          onChanged: (value) =>
                              setDialogState(() => selectedModel = value),
                        ),
                      SizedBox(height: 7),
                      if (!beautifulImage || !AppAi.useChatGpt.value)
                        AppText(
                          _visionModels.any((item) => item.id == selectedModel)
                              ? selectedModelOption.description
                              : 'Model tùy chọn: $selectedModel. Model cần hỗ trợ nhận ảnh đầu vào.',
                          style: TextStyle(
                            color: _muted,
                            fontSize: 11.5,
                            height: 1.25,
                          ),
                        ),
                      SizedBox(height: 16),
                      SizedBox(height: 1),
                      SizedBox(height: 14),
                      AppText(
                        'Ngôn ngữ tạo từ vựng',
                        style: TextStyle(
                          color: _text,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 3),
                      AppText(
                        'AI sẽ gọi tên mọi vật thể bằng ngôn ngữ bạn chọn.',
                        style: TextStyle(color: _muted, fontSize: 12),
                      ),
                      SizedBox(height: 6),
                      ListView(
                        shrinkWrap: true,
                        physics: NeverScrollableScrollPhysics(),
                        children: _languages.map((language) {
                          return RadioListTile<String>(
                            value: language.code,
                            groupValue: selectedLanguage,
                            activeColor: _blue,
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: AppText(
                              language.name,
                              style: TextStyle(
                                color: _text,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            subtitle: AppText(
                              language.code,
                              style: TextStyle(color: _muted),
                            ),
                            onChanged: (value) {
                              if (value != null) {
                                setDialogState(() => selectedLanguage = value);
                              }
                            },
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                AppTextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: AppText('Hủy'),
                ),
                AppFilledButton(
                  onPressed: () => Navigator.pop(
                    dialogContext,
                    _ImageLearningSettingsChoice(
                      languageCode: selectedLanguage,
                      visionModel: selectedModel,
                      beautifulImage: beautifulImage,
                    ),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: _blue,
                    foregroundColor: Colors.white,
                  ),
                  child: AppText('Áp dụng'),
                ),
              ],
            );
          },
        );
      },
    );
    if (result == null || !mounted) return;
    setState(() {
      _selectedLanguageCode = result.languageCode;
      _selectedVisionModel = result.visionModel;
      _beautifulImage = result.beautifulImage;
    });
    await Future.wait([
      AppSettingsStore.setString(
        _generationModeSettingKey,
        result.beautifulImage ? 'beautiful' : 'fast',
      ),
      AppSettingsStore.setString(_languageSettingKey, result.languageCode),
      AppSettingsStore.setString(_visionModelSettingKey, result.visionModel),
    ]);
  }

  Widget _buildCameraView() {
    final controller = _cameraController;
    return Padding(
      padding: EdgeInsets.fromLTRB(14, 12, 14, 10),
      child: AppSurface(
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_pendingImage != null)
              Image.memory(
                _pendingImage!.bytes,
                fit: BoxFit.cover,
                gaplessPlayback: true,
              )
            else if (controller != null && controller.value.isInitialized)
              ValueListenableBuilder<CameraValue>(
                valueListenable: controller,
                builder: (context, value, _) {
                  final orientation =
                      value.previewPauseOrientation ??
                      value.lockedCaptureOrientation ??
                      value.deviceOrientation;
                  final landscape =
                      orientation == DeviceOrientation.landscapeLeft ||
                      orientation == DeviceOrientation.landscapeRight;
                  final ratio = landscape
                      ? value.aspectRatio
                      : 1 / value.aspectRatio;
                  return LayoutBuilder(
                    builder: (context, bounds) => ClipRect(
                      child: FittedBox(
                        fit: BoxFit.cover,
                        child: SizedBox(
                          width: bounds.maxWidth,
                          height: bounds.maxWidth / ratio,
                          child: CameraPreview(controller),
                        ),
                      ),
                    ),
                  );
                },
              )
            else
              Center(
                child: _cameraInitializing
                    ? CircularProgressIndicator(color: _blue)
                    : Padding(
                        padding: EdgeInsets.all(28),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AppIcon(
                              Icons.no_photography_outlined,
                              color: _yellow,
                              size: 54,
                            ),
                            SizedBox(height: 12),
                            AppText(
                              _cameraError,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: _muted),
                            ),
                            SizedBox(height: 12),
                            AppOutlinedButton.icon(
                              onPressed: _initializeCamera,
                              icon: AppIcon(Icons.refresh_rounded),
                              label: AppText('Thử lại camera'),
                            ),
                          ],
                        ),
                      ),
              ),
            Positioned(
              left: 12,
              top: 12,
              child: AppSurface(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                decoration: BoxDecoration(
                  color: Color(0xd9000000),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: AppText(
                  _selectedLanguage.name,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            if (_pendingImage != null && !_imageBusy)
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: AppSurface(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xe6000000),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppText(
                        _analysisError.isEmpty ? 'Ảnh đã chụp' : _analysisError,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 12,
                        children: [
                          AppTextButton(
                            onPressed: _retakePhoto,
                            child: const AppText('Chụp lại'),
                          ),
                          AppTextButton(
                            onPressed: () => _analyzePicked(_pendingImage!),
                            child: const AppText('Nhận diện lại'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openEntry(int index) {
    if (_imageBusy) return;
    setState(() {
      _currentIndex = index;
      _showCamera = false;
      _showImageList = false;
    });
    unawaited(_stopCamera());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _pageController.hasClients) {
        _pageController.jumpToPage(index);
      }
    });
  }

  Widget _buildImageLibraryList() {
    if (_entries.isEmpty) {
      return Center(
        child: AppText('Chưa có ảnh đã lưu', style: TextStyle(color: _muted)),
      );
    }
    return ListView.separated(
      padding: EdgeInsets.all(14),
      itemCount: _entries.length,
      separatorBuilder: (_, __) => SizedBox(height: 10),
      itemBuilder: (context, index) {
        final entry = _entries[index];
        return AppMaterial(
          color: _panel,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _openEntry(index),
            child: Padding(
              padding: EdgeInsets.all(9),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(entry.annotatedPath),
                      width: 78,
                      height: 78,
                      fit: BoxFit.cover,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          entry.displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _text,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        SizedBox(height: 5),
                        AppText(
                          '${entry.languageName} · ${entry.vocabulary.length} từ',
                          style: TextStyle(
                            color: _yellow,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: 3),
                        AppText(
                          _formatImageDate(entry.createdAt),
                          style: TextStyle(color: _muted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  AppIcon(Icons.chevron_right_rounded, color: _muted),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  String _formatImageDate(DateTime value) {
    String two(int number) => number.toString().padLeft(2, '0');
    return '${two(value.day)}/${two(value.month)}/${value.year} '
        '${two(value.hour)}:${two(value.minute)}';
  }

  Widget _buildImageDeck() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = constraints.maxWidth <= 0
            ? 1.0
            : constraints.maxWidth;
        final cardHeight = constraints.maxHeight <= 0
            ? 1.0
            : constraints.maxHeight;
        final verticalTouchFactor =
            (((_imageDragStartLocalY / _imageDragHeight) - 0.5).clamp(
                      -0.5,
                      0.5,
                    ) *
                    2)
                .toDouble();
        final dragPercent = (_imageDragDx / cardWidth)
            .clamp(-1.0, 1.0)
            .toDouble();
        final rotate = dragPercent * 0.35 * verticalTouchFactor;
        final movingBackward = _imageDragDx > 0;
        final peekIndex = movingBackward
            ? _currentIndex - 1
            : _currentIndex + 1;
        final idlePeekIndex = _currentIndex + 1 < _entries.length
            ? _currentIndex + 1
            : _currentIndex - 1;
        final effectivePeekIndex = _isDraggingImage ? peekIndex : idlePeekIndex;
        final farIndex = effectivePeekIndex + (movingBackward ? -1 : 1);

        void resetDrag() {
          setState(() {
            _isDraggingImage = false;
            _imageDragDx = 0;
            _imageDragDy = 0;
          });
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onPanStart: (details) {
            setState(() {
              _isDraggingImage = true;
              _imageDragDx = 0;
              _imageDragDy = 0;
              _imageDragHeight = cardHeight;
              _imageDragStartLocalY = details.localPosition.dy
                  .clamp(0.0, cardHeight)
                  .toDouble();
            });
          },
          onPanUpdate: (details) {
            setState(() {
              _imageDragDx = (_imageDragDx + details.delta.dx)
                  .clamp(-cardWidth * 0.86, cardWidth * 0.86)
                  .toDouble();
              _imageDragDy = (_imageDragDy + details.delta.dy)
                  .clamp(-cardHeight * 0.34, cardHeight * 0.34)
                  .toDouble();
            });
          },
          onPanEnd: (details) {
            final velocityX = details.velocity.pixelsPerSecond.dx;
            final shouldSwipeLeft =
                _imageDragDx < -cardWidth * 0.28 || velocityX < -650;
            final shouldSwipeRight =
                _imageDragDx > cardWidth * 0.28 || velocityX > 650;
            final nextIndex = shouldSwipeLeft
                ? _currentIndex + 1
                : shouldSwipeRight
                ? _currentIndex - 1
                : _currentIndex;
            if (nextIndex >= 0 && nextIndex < _entries.length) {
              setState(() {
                _currentIndex = nextIndex;
                _isDraggingImage = false;
                _imageDragDx = 0;
                _imageDragDy = 0;
              });
            } else {
              resetDrag();
            }
          },
          onPanCancel: resetDrag,
          child: Stack(
            fit: StackFit.expand,
            alignment: Alignment.center,
            children: [
              if (farIndex >= 0 &&
                  farIndex < _entries.length &&
                  farIndex != _currentIndex)
                IgnorePointer(
                  child: Transform.translate(
                    offset: Offset(0, 16),
                    child: Transform.scale(
                      scale: 0.9,
                      child: Opacity(
                        opacity: 0.55,
                        child: _buildImageCard(_entries[farIndex], farIndex),
                      ),
                    ),
                  ),
                ),
              if (effectivePeekIndex >= 0 &&
                  effectivePeekIndex < _entries.length &&
                  effectivePeekIndex != _currentIndex)
                IgnorePointer(
                  child: Transform.translate(
                    offset: Offset(0, 8),
                    child: Transform.scale(
                      scale: 0.96,
                      child: _buildImageCard(
                        _entries[effectivePeekIndex],
                        effectivePeekIndex,
                      ),
                    ),
                  ),
                ),
              Transform.translate(
                offset: Offset(_imageDragDx, _imageDragDy),
                child: Transform.rotate(
                  angle: rotate,
                  child: _buildImageCard(
                    _entries[_currentIndex],
                    _currentIndex,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLibraryDetail(ImageLearningEntry entry) {
    return Column(
      children: [
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 6),
            child: _buildImageDeck(),
          ),
        ),
        SizedBox(
          height: 72,
          child: Listener(
            onPointerSignal: (event) {
              if (event is! PointerScrollEvent ||
                  !_thumbnailScrollController.hasClients) {
                return;
              }
              GestureBinding.instance.pointerSignalResolver.register(event, (
                resolvedEvent,
              ) {
                if (resolvedEvent is! PointerScrollEvent ||
                    !_thumbnailScrollController.hasClients) {
                  return;
                }
                final scrollDelta =
                    resolvedEvent.scrollDelta.dy.abs() >=
                        resolvedEvent.scrollDelta.dx.abs()
                    ? resolvedEvent.scrollDelta.dy
                    : resolvedEvent.scrollDelta.dx;
                final position = _thumbnailScrollController.position;
                final target = (_thumbnailScrollController.offset + scrollDelta)
                    .clamp(position.minScrollExtent, position.maxScrollExtent)
                    .toDouble();
                _thumbnailScrollController.jumpTo(target);
              });
            },
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {
                  PointerDeviceKind.touch,
                  PointerDeviceKind.mouse,
                  PointerDeviceKind.trackpad,
                  PointerDeviceKind.stylus,
                },
              ),
              child: Scrollbar(
                controller: _thumbnailScrollController,
                thumbVisibility: _entries.length > 4,
                scrollbarOrientation: ScrollbarOrientation.bottom,
                child: ListView.separated(
                  controller: _thumbnailScrollController,
                  padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                  scrollDirection: Axis.horizontal,
                  physics: ClampingScrollPhysics(),
                  itemCount: _entries.length,
                  separatorBuilder: (_, __) => SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final selected = index == _currentIndex;
                    return InkWell(
                      onTap: () => setState(() => _currentIndex = index),
                      child: AnimatedContainer(
                        duration: Duration(milliseconds: 160),
                        width: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: selected ? _blue : _border,
                            width: selected ? 2 : 1,
                          ),
                          image: DecorationImage(
                            image: FileImage(
                              File(_entries[index].annotatedPath),
                            ),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomControls(ImageLearningEntry? entry) {
    final showEntryActions = !_showCamera && !_showImageList && entry != null;
    VoidCallback? captureAction;
    if (!_imageBusy) {
      captureAction = _showCamera && _pendingImage == null
          ? _captureAndAnalyze
          : _retakePhoto;
    }
    return AppSurface(
      height:
          (_showCamera ? 86 : 62) + MediaQuery.viewPaddingOf(context).bottom,
      padding: EdgeInsets.fromLTRB(
        12,
        8,
        12,
        8 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: _showCamera
          ? SizedBox.expand(
              child: Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  _ImageShutterButton(onTap: captureAction, busy: _imageBusy),
                  Positioned(
                    right: 0,
                    child: _bottomActionIcon(
                      icon: Icons.add_photo_alternate_rounded,
                      tooltip: 'Chọn ảnh từ máy',
                      onPressed: _imageBusy ? null : _chooseAndAnalyze,
                    ),
                  ),
                ],
              ),
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _bottomActionIcon(
                  icon: Icons.camera_alt_rounded,
                  tooltip: 'Mở camera',
                  color: _blue,
                  onPressed: captureAction,
                ),
                SizedBox(width: 8),
                _bottomActionIcon(
                  icon: Icons.add_photo_alternate_rounded,
                  tooltip: 'Chọn ảnh',
                  onPressed: _imageBusy ? null : _chooseAndAnalyze,
                ),
                if (showEntryActions) ...[
                  SizedBox(width: 8),
                  SizedBox(
                    height: 28,
                    child: VerticalDivider(color: _border, width: 1),
                  ),
                  SizedBox(width: 8),
                  _bottomActionIcon(
                    icon: Icons.style_rounded,
                    tooltip: 'Từ vựng trong ảnh',
                    color: _yellow,
                    onPressed: () => _showVocabularyPopup(entry!),
                  ),
                  SizedBox(width: 8),
                  _bottomActionIcon(
                    icon: Icons.download_rounded,
                    tooltip: 'Lưu ảnh',
                    onPressed: () => _saveAnnotatedImage(entry!),
                  ),
                  SizedBox(width: 8),
                  _bottomActionIcon(
                    icon: Icons.library_add_rounded,
                    tooltip: 'Lưu từ vựng',
                    color: _blue,
                    onPressed: () => _importVocabulary(entry!),
                  ),
                  SizedBox(width: 8),
                  _bottomActionIcon(
                    icon: Icons.delete_outline_rounded,
                    tooltip: 'Xóa ảnh',
                    color: Colors.redAccent,
                    onPressed: () => _deleteEntry(entry!),
                  ),
                ],
              ],
            ),
    );
  }

  void _handleBack() {
    if ((_showImageList || _showCamera) && _entries.isNotEmpty) {
      setState(() {
        _showImageList = false;
        _showCamera = false;
      });
      return;
    }
    Navigator.pop(context);
  }

  final _webImageStudioKey = GlobalKey<_WebImageStudioState>();

  Widget _imagePageWithWeb(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      _buildPage(context),
      WebImageStudio(key: _webImageStudioKey),
    ],
  );

  @override
  Widget build(BuildContext context) => AppRefreshFrame(
    headerOnly: true,
    onRefresh: _refreshImagePage,
    child: _imagePageWithWeb(context),
  );

  Widget _buildPage(BuildContext context) {
    final entry = _currentEntry;
    return appScaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            AppSurface(
              height: 58,
              padding: EdgeInsets.symmetric(horizontal: 8),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: _border)),
              ),
              child: Row(
                children: [
                  StudipheIconButton(
                    liquidGlass: AppAppearance.liquidGlass,
                    onPressed: _handleBack,
                    icon: AppIcon(Icons.arrow_back_rounded, color: _text),
                  ),
                  Expanded(
                    child: AppText(
                      'HỌC ẢNH',
                      style: TextStyle(
                        color: _text,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  AppText(
                    _entries.isEmpty
                        ? '0/0'
                        : '${_currentIndex + 1}/${_entries.length}',
                    style: TextStyle(
                      color: _muted,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(width: 2),
                  StudipheIconButton(
                    liquidGlass: AppAppearance.liquidGlass,
                    tooltip: 'Danh sách ảnh',
                    onPressed: _entries.isEmpty
                        ? null
                        : () {
                            setState(() {
                              _showCamera = false;
                              _showImageList = !_showImageList;
                            });
                          },
                    icon: SvgPicture.asset(
                      'assets/icon/list-ol-solid-full.svg',
                      width: 19,
                      height: 19,
                      colorFilter: ColorFilter.mode(
                        _showImageList ? _blue : _text,
                        BlendMode.srcIn,
                      ),
                    ),
                  ),
                  StudipheIconButton(
                    liquidGlass: AppAppearance.liquidGlass,
                    tooltip: 'Trang AI',
                    onPressed: () => _webImageStudioKey.currentState?.show(
                      AppAi.useChatGpt.value,
                    ),
                    icon: AppIcon(Icons.public, color: _text),
                  ),
                  StudipheIconButton(
                    liquidGlass: AppAppearance.liquidGlass,
                    tooltip: 'Cài đặt học ảnh',
                    onPressed: _imageBusy ? null : _showImageSettings,
                    icon: AppIcon(Icons.settings_rounded, color: _text),
                  ),
                ],
              ),
            ),
            if (_imageBusy)
              Padding(
                padding: EdgeInsets.fromLTRB(14, 8, 14, 2),
                child: Column(
                  children: [
                    LinearProgressIndicator(
                      color: _yellow,
                      backgroundColor: _panel2,
                    ),
                    SizedBox(height: 6),
                    AppText(
                      _status,
                      style: TextStyle(
                        color: _muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: _showCamera
                  ? _buildCameraView()
                  : _showImageList
                  ? _buildImageLibraryList()
                  : _loading
                  ? Center(child: CircularProgressIndicator(color: _blue))
                  : entry == null
                  ? Center(
                      child: AppText(
                        'Chưa có ảnh đã phân tích',
                        style: TextStyle(color: _muted),
                      ),
                    )
                  : _buildLibraryDetail(entry),
            ),
            _buildBottomControls(entry),
          ],
        ),
      ),
    );
  }
}
