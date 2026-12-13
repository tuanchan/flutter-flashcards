part of flutterflashcard_main;

/// Uses the same editable picker in general settings and image learning.
class GeminiModelPicker extends StatefulWidget {
  final String value;
  final List<String> initialModels;
  final ValueChanged<String> onChanged;
  final String Function()? apiKey;
  final bool ttsOnly;
  const GeminiModelPicker({
    super.key,
    required this.value,
    required this.initialModels,
    required this.onChanged,
    this.apiKey,
    this.ttsOnly = false,
  });
  @override
  State<GeminiModelPicker> createState() => _GeminiModelPickerState();
}

class _GeminiModelPickerState extends State<GeminiModelPicker> {
  late final TextEditingController _controller;
  late List<String> _models;
  bool _loading = false;
  String _message = '';
  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.value);
    _models = [...widget.initialModels];
  }

  @override
  void didUpdateWidget(covariant GeminiModelPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value && _controller.text != widget.value) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply(String value) {
    final normalized = value.trim().replaceFirst(RegExp(r'^models/'), '');
    if (normalized.isEmpty) return;
    _controller.text = normalized;
    widget.onChanged(normalized);
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _message = '';
    });
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 20);
    try {
      final key = widget.apiKey?.call().trim();
      final apiKey = key?.isNotEmpty == true
          ? key!
          : await GeminiFlashLiteClient._apiKey();
      final models = <String>{};
      String? page;
      do {
        final uri = Uri.https(
          'generativelanguage.googleapis.com',
          '/v1beta/models',
          {'pageSize': '1000', if (page != null) 'pageToken': page},
        );
        final request = await client
            .getUrl(uri)
            .timeout(const Duration(seconds: 20));
        request.headers.set('x-goog-api-key', apiKey);
        final response = await request.close().timeout(
          const Duration(seconds: 25),
        );
        final body = await response
            .transform(utf8.decoder)
            .join()
            .timeout(const Duration(seconds: 25));
        if (response.statusCode != 200) {
          throw Exception(
            'Không tải được danh sách (HTTP ${response.statusCode}). Kiểm tra API key và kết nối.',
          );
        }
        final data = jsonDecode(body) as Map<String, dynamic>;
        for (final item in (data['models'] as List? ?? [])) {
          if (widget.ttsOnly
              ? item['name'].toString().toLowerCase().contains('tts')
              : (item['supportedGenerationMethods'] as List? ?? []).contains(
                  'generateContent',
                )) {
            final name = (item['name'] as String).replaceFirst(
              RegExp(r'^models/'),
              '',
            );
            models.add(name);
          }
        }
        page = data['nextPageToken'] as String?;
      } while (page != null && page.isNotEmpty);
      if (!mounted) return;
      setState(() {
        _models = models.toList()..sort();
        _message = _models.isEmpty ? 'Không có model phù hợp.' : '';
      });
      if (_models.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Đã tải ${_models.length} model.')),
        );
      }
    } catch (error) {
      if (mounted)
        setState(
          () => _message = error is TimeoutException
              ? 'Hết thời gian tải model. Vui lòng thử lại.'
              : error.toString(),
        );
    } finally {
      client.close(force: true);
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = {
      ..._models,
      widget.value,
    }.where((x) => x.isNotEmpty).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          decoration: InputDecoration(
            labelText: 'Model',
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 12,
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 72,
              maxWidth: 72,
              minHeight: 40,
            ),
            suffixIcon: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 36,
                  height: 40,
                  child: AppPopupMenuButton<String>(
                    tooltip: 'Chọn model hoặc nhập trực tiếp',
                    initialValue: widget.value,
                    padding: EdgeInsets.zero,
                    icon: const Icon(Icons.expand_more_rounded, size: 20),
                    constraints: BoxConstraints(
                      minWidth: 200,
                      maxWidth: math.min(
                        320.0,
                        MediaQuery.sizeOf(context).width - 32,
                      ),
                    ),
                    onSelected: _apply,
                    itemBuilder: (_) => options
                        .map(
                          (model) => AppPopupMenuItem<String>(
                            value: model,
                            child: AppText(
                              model,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(),
                  ),
                ),
                SizedBox(
                  width: 36,
                  height: 40,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    tooltip: 'Tải danh sách model',
                    onPressed: _loading ? null : _load,
                    icon: _loading
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.cloud_download_outlined, size: 18),
                  ),
                ),
              ],
            ),
          ),
          onSubmitted: _apply,
          onChanged: (value) {
            final name = value.trim().replaceFirst(RegExp(r'^models/'), '');
            if (name.isNotEmpty) widget.onChanged(name);
          },
        ),
        if (_message.isNotEmpty)
          AppText(_message, style: const TextStyle(fontSize: 12)),
      ],
    );
  }
}
