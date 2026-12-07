part of flutterflashcard_main;

const _speakingTtsSettingKey = 'speaking.tts.config';
const _speakingTtsSecretKey = 'speaking.tts.geminiApiKey';

extension SpeakingTtsSettings on _SpeakingPracticePageState {
  Future<void> _loadVoiceSettings() async {
    final saved = await AppSettingsStore.getString(_speakingTtsSettingKey);
    var config = const SpeakingTtsConfig();
    var sharedKey = true;
    if (saved != null) {
      try {
        final data = jsonDecode(saved) as Map<String, dynamic>;
        config = SpeakingTtsConfig.fromJson(data);
        sharedKey = data['useSharedKey'] != false;
      } catch (_) {
        /* Older or malformed settings use safe defaults. */
      }
    }
    var key = '';
    try {
      key =
          await const FlutterSecureStorage().read(key: _speakingTtsSecretKey) ??
          '';
    } catch (_) {
      /* Missing device secrets must not prevent course loading. */
    }
    if (!mounted) return;
    _updateVoiceState(() {
      _voiceConfig = config;
      _useSharedGeminiKey = sharedKey;
      _geminiVoiceKey = key;
      _edgeVoiceOptions = List.of(_desktopEdgeVoices);
    });
  }

  Widget _buildVoiceSettingsButton() => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: AppTextButton.icon(
      onPressed: _busy || _savingDialogue ? null : _showVoiceSettings,
      icon: _voiceConfig.provider == 'gemini'
          ? geminiColorIcon(size: 18)
          : const Icon(Icons.record_voice_over_outlined, size: 18),
      label: Text(
        'Giọng đọc · ${_voiceConfig.provider == 'edge' ? 'Edge TTS' : 'Gemini'}',
      ),
    ),
  );

  Future<void> _showVoiceSettings() async {
    if (_voiceSettingsOpen || _savingDialogue) return;
    _voiceSettingsOpen = true;
    try {
      final sharedKey = await GeminiFlashLiteClient._apiKey();
      if (!mounted) return;
      final result = await showAppDialog<_SpeakingVoiceSelection>(
        context: context,
        builder: (_) => _SpeakingVoiceSettingsDialog(
          config: _voiceConfig,
          apiKey: _geminiVoiceKey,
          useSharedKey: _useSharedGeminiKey,
          sharedApiKey: sharedKey,
          language: _languageCode,
          voices: _edgeVoiceOptions,
          loadVoices: _voiceClient.edgeVoices,
        ),
      );
      if (!mounted || result == null) return;
      _voiceClient.cancel();
      await _stopPlayback();
      if (!mounted) return;
      _updateVoiceState(() {
        final previous = {..._voiceConfig.toJson()}..remove('prepareAudio');
        final next = {...result.config.toJson()}..remove('prepareAudio');
        if (jsonEncode(previous) != jsonEncode(next)) {
          _savedDialogueId = null;
          _savedAudioPaths = {};
        }
        _voiceConfig = result.config;
        _geminiVoiceKey = result.apiKey;
        _useSharedGeminiKey = result.useSharedKey;
        _edgeVoiceOptions = result.voices;
        _audioStatus = '';
      });
      unawaited(_prepareDialogueAudio());
    } finally {
      _voiceSettingsOpen = false;
    }
  }

  Future<String> _voiceApiKey(SpeakingTtsConfig config) async =>
      config.provider != 'gemini'
      ? ''
      : (_useSharedGeminiKey
            ? await GeminiFlashLiteClient._apiKey()
            : _geminiVoiceKey);

  Future<void> _stopPlayback() async {
    _audioSession++;
    if (mounted)
      _updateVoiceState(() {
        _playingIndex = null;
        _audioLoadingIndex = null;
      });
    if (_useWindowsDebugAudio) {
      _windowsDebugAudio.stop();
    } else {
      await _audio.stop();
    }
  }

  Future<void> _prepareDialogueAudio() async {
    final lines = _lines, config = _voiceConfig;
    if (!config.prepareAudio ||
        lines.isEmpty ||
        _savingDialogue ||
        _savedAudioPaths.length == lines.length)
      return;
    final aiLines = lines.where((line) => line['user'] != true).toList();
    try {
      final key = await _voiceApiKey(config);
      for (var i = 0; i < aiLines.length; i++) {
        if (!mounted ||
            _savingDialogue ||
            !identical(_lines, lines) ||
            !identical(_voiceConfig, config))
          return;
        _updateVoiceState(
          () => _audioStatus =
              'Đang chuẩn bị giọng AI: ${i + 1}/${aiLines.length}',
        );
        final line = aiLines[i];
        await _audioForLine(line, config, key);
      }
      if (mounted &&
          identical(_lines, lines) &&
          identical(_voiceConfig, config)) {
        _updateVoiceState(
          () => _audioStatus = 'Đã chuẩn bị ${aiLines.length} câu AI.',
        );
      }
    } on SpeakingTtsCancelled {
      /* Changing scripts/settings intentionally cancels preparation. */
    } catch (error) {
      if (mounted &&
          identical(_lines, lines) &&
          identical(_voiceConfig, config)) {
        _updateVoiceState(
          () => _audioStatus = error is FormatException
              ? error.message
              : 'Chưa chuẩn bị xong giọng đọc. Bấm nghe để thử lại.',
        );
      }
    }
  }

  Future<void> _speak(Map<String, dynamic> line) async {
    final index = _lines.indexOf(line);
    if (_playingIndex == index || _audioLoadingIndex == index) {
      await _stopPlayback();
      return;
    }
    _speechSession++;
    await _speech.stop();
    await _stopPlayback();
    if (!mounted || index < 0) return;
    final session = _audioSession;
    final config = _voiceConfig;
    _updateVoiceState(() {
      _recording = null;
      _audioLoadingIndex = index;
      _error = '';
    });
    try {
      final key = await _voiceApiKey(config);
      if (!mounted || session != _audioSession) return;
      final file = await _audioForLine(line, config, key);
      if (!mounted || session != _audioSession) return;
      if (_useWindowsDebugAudio) {
        await _windowsDebugAudio.play(
          file,
          onStarted: () {
            if (mounted && session == _audioSession)
              _updateVoiceState(() {
                _audioLoadingIndex = null;
                _playingIndex = index;
              });
          },
        );
        return;
      }
      await _audio.setFilePath(file.path).timeout(const Duration(seconds: 20));
      if (!mounted || session != _audioSession) return;
      _updateVoiceState(() {
        _audioLoadingIndex = null;
        _playingIndex = index;
      });
      await _audio.play();
    } on SpeakingTtsCancelled {
      /* The active script or configuration changed. */
    } on TimeoutException {
      if (mounted && session == _audioSession) {
        if (_useWindowsDebugAudio) {
          _windowsDebugAudio.stop();
        } else {
          unawaited(_audio.stop().catchError((_) {}));
        }
        _updateVoiceState(
          () => _error = 'Mở âm thanh quá lâu. Hãy thử phát lại.',
        );
      }
    } on MissingPluginException {
      if (mounted && session == _audioSession) {
        _updateVoiceState(
          () => _error = 'Chưa nạp bộ phát âm thanh. Hãy đóng và mở lại app.',
        );
      }
    } catch (error) {
      if (mounted && session == _audioSession)
        _updateVoiceState(
          () => _error = error is FormatException
              ? error.message
              : 'Không phát được giọng đọc. Kiểm tra kết nối rồi thử lại.',
        );
    } finally {
      if (mounted && session == _audioSession)
        _updateVoiceState(() {
          _audioLoadingIndex = null;
          _playingIndex = null;
        });
    }
  }
}

class _SpeakingSwitchRow extends StatelessWidget {
  final String label;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;
  const _SpeakingSwitchRow({
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
  });

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onChanged == null ? null : () => onChanged!(!value),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(label),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    AppText(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 12,
                        color: AiUiColors.of(context).muted,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            AppSwitch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    ),
  );
}

class _SpeakingVoiceSelection {
  final SpeakingTtsConfig config;
  final String apiKey;
  final bool useSharedKey;
  final List<Map<String, String>> voices;
  const _SpeakingVoiceSelection(
    this.config,
    this.apiKey,
    this.useSharedKey,
    this.voices,
  );
}

class _SpeakingVoiceSettingsDialog extends StatefulWidget {
  final SpeakingTtsConfig config;
  final String apiKey, sharedApiKey, language;
  final bool useSharedKey;
  final List<Map<String, String>> voices;
  final Future<List<Map<String, String>>> Function() loadVoices;
  const _SpeakingVoiceSettingsDialog({
    required this.config,
    required this.apiKey,
    required this.useSharedKey,
    required this.sharedApiKey,
    required this.language,
    required this.voices,
    required this.loadVoices,
  });
  @override
  State<_SpeakingVoiceSettingsDialog> createState() =>
      _SpeakingVoiceSettingsDialogState();
}

class _SpeakingVoiceSettingsDialogState
    extends State<_SpeakingVoiceSettingsDialog> {
  late String provider, edgeVoice, model, geminiVoice;
  late double rate;
  late bool prepare, sharedKey;
  bool showKey = false, loadingVoices = false, saving = false;
  bool get dialogActive => mounted;
  String message = '';
  late final TextEditingController keyController,
      styleController,
      voiceController;
  late List<Map<String, String>> edgeVoiceOptions;
  @override
  void initState() {
    super.initState();
    final config = widget.config;
    provider = config.provider;
    edgeVoice = config.edgeVoice;
    model = config.geminiModel;
    geminiVoice = config.geminiVoice;
    rate = config.rate.toDouble();
    prepare = config.prepareAudio;
    sharedKey = widget.useSharedKey;
    keyController = TextEditingController(text: widget.apiKey);
    styleController = TextEditingController(text: config.style);
    voiceController = TextEditingController(text: geminiVoice);
    edgeVoiceOptions = List.of(widget.voices);
  }

  void update(VoidCallback change) {
    if (mounted) setState(change);
  }

  @override
  void dispose() {
    keyController.dispose();
    styleController.dispose();
    voiceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dialogContext = context;
    final language = widget.language
        .toLowerCase()
        .replaceAll('_', '-')
        .split('-')
        .first;
    final voices = edgeVoiceOptions
        .where((v) => v['locale']!.toLowerCase().split('-').first == language)
        .toList();
    final options = <String, String>{
      '': 'Tự chọn theo ngôn ngữ học phần',
      for (final voice in voices) voice['id']!: voice['label']!,
    };
    if (edgeVoice.isNotEmpty && !options.containsKey(edgeVoice))
      options[edgeVoice] = edgeVoice;

    return LayoutBuilder(
      builder: (context, constraints) {
        final available = math.max(
          0.0,
          constraints.maxHeight - MediaQuery.viewInsetsOf(context).bottom - 40,
        );
        return AppDialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 20,
          ),
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: 460, maxHeight: available),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: AppText(
                          'Giọng đọc',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      StudipheIconButton(
                        liquidGlass: AppAppearance.liquidGlass,
                        tooltip: 'Đóng',
                        onPressed: saving
                            ? null
                            : () => Navigator.pop(dialogContext),
                        icon: const AppIcon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      StudipheDropdownButtonFormField<String>(
                        key: ValueKey(provider),
                        liquidGlass: AppAppearance.liquidGlass,
                        value: provider,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Nguồn tạo giọng',
                        ),
                        items: const [
                          AppDropdownMenuItem(
                            value: 'edge',
                            child: AppText('Edge TTS'),
                          ),
                          AppDropdownMenuItem(
                            value: 'gemini',
                            child: AppText('Gemini TTS'),
                          ),
                        ],
                        onChanged: saving
                            ? null
                            : (v) => update(() {
                                provider = v!;
                                message = '';
                              }),
                      ),
                      const SizedBox(height: 14),
                      if (provider == 'edge') ...[
                        StudipheDropdownButtonFormField<String>(
                          key: ValueKey('edge:$edgeVoice:${options.length}'),
                          liquidGlass: AppAppearance.liquidGlass,
                          value: edgeVoice,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Giọng Edge',
                          ),
                          items: options.entries
                              .map(
                                (e) => AppDropdownMenuItem(
                                  value: e.key,
                                  child: AppText(
                                    e.value,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: saving
                              ? null
                              : (v) => update(() => edgeVoice = v!),
                        ),
                        AppTextButton.icon(
                          onPressed: loadingVoices || saving
                              ? null
                              : () async {
                                  update(() {
                                    loadingVoices = true;
                                    message = '';
                                  });
                                  try {
                                    final voices = await widget.loadVoices();
                                    if (!mounted || !dialogContext.mounted)
                                      return;
                                    update(() => edgeVoiceOptions = voices);
                                    update(
                                      () => message =
                                          'Đã tải ${voices.length} giọng.',
                                    );
                                  } catch (_) {
                                    if (dialogContext.mounted)
                                      update(
                                        () => message =
                                            'Chưa tải được giọng. Hãy thử lại.',
                                      );
                                  } finally {
                                    if (dialogContext.mounted)
                                      update(() => loadingVoices = false);
                                  }
                                },
                          icon: const Icon(Icons.cloud_download_outlined),
                          label: Text(
                            loadingVoices
                                ? 'Đang tải…'
                                : 'Tải danh sách giọng Edge',
                          ),
                        ),
                      ],
                      if (provider == 'gemini') ...[
                        _SpeakingSwitchRow(
                          label: 'Dùng key chung',
                          value: sharedKey,
                          onChanged: saving
                              ? null
                              : (v) => update(() => sharedKey = v),
                        ),
                        if (!sharedKey)
                          TextField(
                            controller: keyController,
                            obscureText: !showKey,
                            decoration: InputDecoration(
                              labelText: 'API key riêng',
                              suffixIcon: IconButton(
                                onPressed: () =>
                                    update(() => showKey = !showKey),
                                icon: Icon(
                                  showKey
                                      ? Icons.visibility_off_outlined
                                      : Icons.visibility_outlined,
                                ),
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                        GeminiModelPicker(
                          value: model,
                          ttsOnly: true,
                          apiKey: () => sharedKey
                              ? widget.sharedApiKey
                              : keyController.text,
                          initialModels: const [
                            'gemini-3.8-flash-tts',
                            'gemini-3.8-flash-lite-tts',
                            'gemini-3.1-flash-tts-preview',
                            'gemini-2.5-flash-preview-tts',
                          ],
                          onChanged: (v) => update(() => model = v),
                        ),
                        const SizedBox(height: 12),
                        StudipheDropdownButtonFormField<String>(
                          key: ValueKey('gemini:$geminiVoice'),
                          liquidGlass: AppAppearance.liquidGlass,
                          value: geminiVoice,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Giọng Gemini',
                          ),
                          items:
                              {
                                    'Kore',
                                    'Puck',
                                    'Charon',
                                    'Fenrir',
                                    'Aoede',
                                    'Leda',
                                    'Orus',
                                    'Zephyr',
                                    geminiVoice,
                                  }
                                  .map(
                                    (v) => AppDropdownMenuItem(
                                      value: v,
                                      child: AppText(v),
                                    ),
                                  )
                                  .toList(),
                          onChanged: (v) => update(() {
                            geminiVoice = v!;
                            voiceController.text = v;
                          }),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: voiceController,
                          decoration: const InputDecoration(
                            labelText: 'Hoặc nhập tên / ID giọng Gemini',
                          ),
                          onChanged: (v) {
                            if (v.trim().isNotEmpty)
                              update(() => geminiVoice = v.trim());
                          },
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: styleController,
                          minLines: 2,
                          maxLines: 4,
                          decoration: const InputDecoration(
                            labelText: 'Cách đọc / ngữ điệu',
                            hintText: 'Đọc rõ, tự nhiên, tốc độ vừa phải…',
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      AppText('Tốc độ: ${(100 + rate).round()}%'),
                      Slider(
                        value: rate,
                        min: -50,
                        max: 50,
                        divisions: 20,
                        onChanged: saving
                            ? null
                            : (v) => update(() => rate = v),
                      ),
                      _SpeakingSwitchRow(
                        value: prepare,
                        label: 'Tạo trước giọng AI',
                        subtitle: provider == 'gemini'
                            ? 'Mỗi câu mới dùng một lượt API.'
                            : null,
                        onChanged: saving
                            ? null
                            : (v) => update(() => prepare = v),
                      ),
                      if (message.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: AppText(message),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    children: [
                      AppTextButton(
                        onPressed: saving
                            ? null
                            : () => Navigator.pop(dialogContext),
                        child: const Text('Hủy'),
                      ),
                      AppTextButton(
                        onPressed: saving
                            ? null
                            : () async {
                                if (provider == 'gemini' &&
                                    !sharedKey &&
                                    keyController.text.trim().isEmpty) {
                                  update(
                                    () => message =
                                        'Hãy nhập API key riêng hoặc dùng key từ Cài đặt chung.',
                                  );
                                  return;
                                }
                                if (model.trim().isEmpty ||
                                    geminiVoice.trim().isEmpty) {
                                  update(
                                    () => message =
                                        'Hãy nhập model và giọng Gemini.',
                                  );
                                  return;
                                }
                                update(() {
                                  saving = true;
                                  message = '';
                                });
                                final config = SpeakingTtsConfig(
                                  provider: provider,
                                  edgeVoice: edgeVoice,
                                  geminiModel: model.trim(),
                                  geminiVoice: geminiVoice.trim(),
                                  style: styleController.text.trim(),
                                  rate: rate.round(),
                                  prepareAudio: prepare,
                                );
                                final savedKey = keyController.text.trim();
                                try {
                                  await const FlutterSecureStorage().write(
                                    key: _speakingTtsSecretKey,
                                    value: savedKey,
                                  );
                                  await AppSettingsStore.setString(
                                    _speakingTtsSettingKey,
                                    jsonEncode({
                                      ...config.toJson(),
                                      'useSharedKey': sharedKey,
                                    }),
                                  );
                                  if (!mounted) return;
                                  Navigator.pop(
                                    dialogContext,
                                    _SpeakingVoiceSelection(
                                      config,
                                      savedKey,
                                      sharedKey,
                                      edgeVoiceOptions,
                                    ),
                                  );
                                } catch (_) {
                                  if (dialogActive && dialogContext.mounted)
                                    update(
                                      () => message =
                                          'Không lưu được cấu hình giọng đọc. Vui lòng thử lại.',
                                    );
                                } finally {
                                  if (dialogActive && dialogContext.mounted)
                                    update(() => saving = false);
                                }
                              },
                        child: Text(saving ? 'Đang lưu…' : 'Lưu'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

const _desktopEdgeVoices = <Map<String, String>>[
  {
    "id": "zh-CN-XiaoxiaoNeural",
    "label": "China - Xiaoxiao (Nữ)",
    "locale": "zh-CN",
  },
  {
    "id": "zh-CN-YunxiNeural",
    "label": "China - Yunxi (Nam)",
    "locale": "zh-CN",
  },
  {
    "id": "zh-TW-HsiaoChenNeural",
    "label": "Taiwan - HsiaoChen (Nữ)",
    "locale": "zh-TW",
  },
  {
    "id": "zh-TW-YunJheNeural",
    "label": "Taiwan - YunJhe (Nam)",
    "locale": "zh-TW",
  },
  {
    "id": "en-US-JennyNeural",
    "label": "United States - Jenny (Nữ)",
    "locale": "en-US",
  },
  {
    "id": "en-US-GuyNeural",
    "label": "United States - Guy (Nam)",
    "locale": "en-US",
  },
  {
    "id": "en-GB-SoniaNeural",
    "label": "United Kingdom - Sonia (Nữ)",
    "locale": "en-GB",
  },
  {
    "id": "en-GB-RyanNeural",
    "label": "United Kingdom - Ryan (Nam)",
    "locale": "en-GB",
  },
  {
    "id": "vi-VN-HoaiMyNeural",
    "label": "Vietnam - HoaiMy (Nữ)",
    "locale": "vi-VN",
  },
  {
    "id": "vi-VN-NamMinhNeural",
    "label": "Vietnam - NamMinh (Nam)",
    "locale": "vi-VN",
  },
  {
    "id": "ja-JP-NanamiNeural",
    "label": "Japan - Nanami (Nữ)",
    "locale": "ja-JP",
  },
  {
    "id": "ja-JP-KeitaNeural",
    "label": "Japan - Keita (Nam)",
    "locale": "ja-JP",
  },
  {"id": "ko-KR-SunHiNeural", "label": "Korea - SunHi (Nữ)", "locale": "ko-KR"},
  {
    "id": "ko-KR-InJoonNeural",
    "label": "Korea - InJoon (Nam)",
    "locale": "ko-KR",
  },
  {
    "id": "de-DE-KatjaNeural",
    "label": "Germany - Katja (Nữ)",
    "locale": "de-DE",
  },
  {
    "id": "de-DE-ConradNeural",
    "label": "Germany - Conrad (Nam)",
    "locale": "de-DE",
  },
  {
    "id": "fr-FR-DeniseNeural",
    "label": "France - Denise (Nữ)",
    "locale": "fr-FR",
  },
  {
    "id": "fr-FR-HenriNeural",
    "label": "France - Henri (Nam)",
    "locale": "fr-FR",
  },
  {
    "id": "es-ES-ElviraNeural",
    "label": "Spain - Elvira (Nữ)",
    "locale": "es-ES",
  },
  {
    "id": "es-ES-AlvaroNeural",
    "label": "Spain - Alvaro (Nam)",
    "locale": "es-ES",
  },
  {
    "id": "ru-RU-SvetlanaNeural",
    "label": "Russia - Svetlana (Nữ)",
    "locale": "ru-RU",
  },
  {
    "id": "ru-RU-DmitryNeural",
    "label": "Russia - Dmitry (Nam)",
    "locale": "ru-RU",
  },
];
