part of flutterflashcard_main;

class ChatGptSettingsCard extends StatefulWidget {
  const ChatGptSettingsCard({super.key});
  @override
  State<ChatGptSettingsCard> createState() => _ChatGptSettingsCardState();
}

class _ChatGptSettingsCardState extends State<ChatGptSettingsCard> {
  bool _busy = false;
  String _message = '', _account = '', _model = '';
  List<Map<String, String>> _models = [];
  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    try {
      final saved = await ChatGptClient.instance.auth.saved();
      final model = await AppAi.gptModel();
      if (!mounted) return;
      setState(() {
        _account = saved?['label'] as String? ?? '';
        _model = model;
      });
      if (saved != null) await _fetchModels();
    } catch (e) {
      if (mounted) setState(() => _message = _error(e));
    }
  }

  String _error(Object e) => e is FormatException
      ? e.message
      : 'Chưa kết nối được ChatGPT. Hãy thử lại.';
  Future<void> _fetchModels() async {
    final models = await ChatGptClient.instance.models();
    final selected = models.any((m) => m['id'] == _model)
        ? _model
        : models.first['id']!;
    await AppSettingsStore.setString('ai.chatgpt.model', selected);
    if (mounted)
      setState(() {
        _models = models;
        _model = selected;
      });
  }

  Future<void> _action(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = '';
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => _message = _error(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Observe appearance changes for legacy explicit styles.
    final c = AiUiColors.of(context);
    Widget choice(String label, bool selected, VoidCallback onTap) => InkWell(
      onTap: _busy ? null : onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: AppText(
                label,
                style: TextStyle(color: c.text, fontWeight: FontWeight.w700),
              ),
            ),
            AppSurface(
              width: 25,
              height: 25,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? const Color(0xff1684ff) : Colors.transparent,
                border: Border.all(color: c.text, width: 1.5),
              ),
              child: selected
                  ? AppIcon(Icons.check_rounded, color: Colors.white, size: 17)
                  : null,
            ),
          ],
        ),
      ),
    );
    return AppSurface(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: c.panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: c.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/icon/openai.svg',
                width: 23,
                height: 23,
                colorFilter: ColorFilter.mode(
                  Theme.of(context).colorScheme.onSurface,
                  BlendMode.srcIn,
                ),
              ),
              const SizedBox(width: 10),
              AppText(
                'ChatGPT',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurface,
                  fontWeight: FontWeight.w900,
                  fontSize: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder<bool>(
            valueListenable: AppAi.useChatGpt,
            builder: (context, gpt, _) => Column(
              children: [
                choice(
                  'Sử dụng ChatGPT',
                  gpt,
                  () => _action(() => AppAi.select(true)),
                ),
                choice(
                  'Sử dụng Gemini',
                  !gpt,
                  () => _action(() => AppAi.select(false)),
                ),
              ],
            ),
          ),
          AppText(
            _account.isEmpty
                ? 'Đăng nhập bằng tài khoản ChatGPT như app TOEIC.'
                : _account,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          if (_models.isNotEmpty)
            StudipheDropdownButtonFormField<String>(
              liquidGlass: AppAppearance.liquidGlass,
              initialValue: _model,
              isExpanded: true,
              dropdownColor: AppAppearance.menuFill,
              borderRadius: BorderRadius.circular(12),
              icon: AppIcon(Icons.keyboard_arrow_down_rounded, color: c.muted),
              style: TextStyle(
                color: c.text,
                fontWeight: FontWeight.w800,
                fontSize: 14,
              ),
              decoration: InputDecoration(
                filled: true,
                fillColor: AppAppearance.controlFill,
                prefixIcon: AppIcon(
                  Icons.psychology_outlined,
                  color: c.muted,
                  size: 20,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: c.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: c.blue, width: 1.2),
                ),
              ),
              items: [
                for (final m in _models)
                  AppDropdownMenuItem(
                    value: m['id'],
                    child: AppText(m['name']!, overflow: TextOverflow.ellipsis),
                  ),
              ],
              onChanged: _busy
                  ? null
                  : (v) {
                      if (v != null)
                        _action(() async {
                          await AppSettingsStore.setString(
                            'ai.chatgpt.model',
                            v,
                          );
                          if (mounted) setState(() => _model = v);
                        });
                    },
            ),
          const SizedBox(height: 12),
          AppAiButton(
            colors: c,
            onTap: _busy
                ? null
                : () => _action(() async {
                    await ChatGptClient.instance.auth.signIn();
                    await _load();
                  }),
            text: _account.isEmpty ? 'Continue with ChatGPT' : 'Đăng nhập lại',
          ),
          if (_account.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: AppAiButton(
                    colors: c,
                    onTap: _busy ? null : () => _action(_fetchModels),
                    text: 'Tải model',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: AppAiButton(
                    colors: c,
                    onTap: _busy
                        ? null
                        : () => _action(() async {
                            await ChatGptClient.instance.auth.signOut();
                            if (mounted)
                              setState(() {
                                _account = '';
                                _models = [];
                              });
                          }),
                    text: 'Đổi tài khoản',
                  ),
                ),
              ],
            ),
          ],
          if (_busy)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: LinearProgressIndicator(),
            ),
          if (_message.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: AppText(
                _message,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}
