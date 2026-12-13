import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import '../../../core/theme/studiphe_glass.dart';
import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'selection_tools_cubit.dart';
import '../domain/speech_practice.dart';

class SelectionToolsScope extends InheritedWidget {
  final void Function(String text, bool speaking) open;
  const SelectionToolsScope({
    super.key,
    required this.open,
    required super.child,
  });
  static SelectionToolsScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<SelectionToolsScope>();
  @override
  bool updateShouldNotify(SelectionToolsScope oldWidget) =>
      open != oldWidget.open;
}

class SelectionToolsHost extends StatefulWidget {
  final SelectionToolsCubit Function(String text) create;
  final Widget child;
  const SelectionToolsHost({
    super.key,
    required this.create,
    required this.child,
  });
  @override
  State<SelectionToolsHost> createState() => _SelectionToolsHostState();
}

class _SelectionToolsHostState extends State<SelectionToolsHost> {
  SelectionToolsCubit? _cubit;
  String _text = '';
  bool _speaking = false;
  Offset? _position;
  int _session = 0;
  void _open(String text, bool speaking) {
    if (text.trim().isEmpty) return;
    final previous = _cubit;
    if (previous != null) unawaited(previous.close());
    final next = widget.create(text);
    setState(() {
      _cubit = next;
      _text = text;
      _speaking = speaking;
      _position = null;
      _session++;
    });
    if (speaking) unawaited(next.initialize());
  }

  void _close() {
    final previous = _cubit;
    setState(() => _cubit = null);
    if (previous != null) unawaited(previous.close());
  }

  @override
  void dispose() {
    final previous = _cubit;
    if (previous != null) unawaited(previous.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SelectionToolsScope(
    open: _open,
    child: LayoutBuilder(
      builder: (context, bounds) {
        final width = math.max(0.0, math.min(430.0, bounds.maxWidth - 16));
        final height = math.max(0.0, math.min(520.0, bounds.maxHeight - 16));
        final maxX = math.max(8.0, bounds.maxWidth - width - 8),
            maxY = math.max(8.0, bounds.maxHeight - height - 8);
        final raw = _position ?? Offset(maxX, math.min(60, maxY));
        final position = Offset(
          raw.dx.clamp(8.0, maxX),
          raw.dy.clamp(8.0, maxY),
        );
        return Stack(
          children: [
            Positioned.fill(child: widget.child),
            if (_cubit != null)
              Positioned(
                left: position.dx,
                top: position.dy,
                width: width,
                height: height,
                child: BlocProvider.value(
                  value: _cubit!,
                  child: _FloatingSelectionTools(
                    key: ValueKey(_session),
                    text: _text,
                    speaking: _speaking,
                    onClose: _close,
                    onDrag: (delta) =>
                        setState(() => _position = position + delta),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );
}

class PronunciationPopup extends StatelessWidget {
  final String title;
  final bool liquidGlass;
  final String text;
  final String languageCode;
  final SelectionToolsCubit cubit;
  final VoidCallback onClose;
  const PronunciationPopup({
    this.title = 'Luyện nói',
    super.key,
    required this.text,
    required this.cubit,
    required this.onClose,
    this.languageCode = 'en-US',
    this.liquidGlass = false,
  });
  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: cubit,
    child: _FloatingSelectionTools(
      title: title,
      text: text,
      languageCode: languageCode,
      speaking: true,
      onClose: onClose,
      onDrag: (_) {},
      liquidGlass: liquidGlass,
    ),
  );
}

class _FloatingSelectionTools extends StatefulWidget {
  final String title;
  final bool liquidGlass;
  final String text;
  final String languageCode;
  final bool speaking;
  final VoidCallback onClose;
  final ValueChanged<Offset> onDrag;
  const _FloatingSelectionTools({
    this.title = 'Luyện nói',
    super.key,
    required this.text,
    required this.speaking,
    required this.onClose,
    required this.onDrag,
    this.languageCode = 'en-US',
    this.liquidGlass = false,
  });
  @override
  State<_FloatingSelectionTools> createState() =>
      _FloatingSelectionToolsState();
}

class _FloatingSelectionToolsState extends State<_FloatingSelectionTools> {
  final _input = TextEditingController(
    text: 'Giải thích nghĩa, ngữ pháp và cách dùng đoạn này.',
  );
  final _region = TextEditingController();
  final _key = TextEditingController();
  final _scroll = ScrollController();
  final _tts = FlutterTts();
  Future<void> _speak(String word) async {
    try {
      await _tts.stop();
      var locale = widget.languageCode.replaceAll('_', '-');
      if (locale.toLowerCase().startsWith('zh-hant')) locale = 'zh-TW';
      if (locale.toLowerCase().startsWith('zh-hans')) locale = 'zh-CN';
      await _tts.setLanguage(
        const {
              'en': 'en-US',
              'de': 'de-DE',
              'ja': 'ja-JP',
              'ko': 'ko-KR',
              'zh': 'zh-CN',
            }[locale] ??
            locale,
      );
      await _tts.setSpeechRate(.45);
      await _tts.speak(word);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Không phát được giọng đọc. Kiểm tra gói giọng nói của thiết bị.',
            ),
          ),
        );
      }
    }
  }

  @override
  void dispose() {
    unawaited(_tts.stop());
    _input.dispose();
    _region.dispose();
    _key.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) => BlocConsumer<SelectionToolsCubit, SelectionToolsState>(
      listener: (context, state) {
        if (_region.text.isEmpty && state.settings.region.isNotEmpty) {
          _region.text = state.settings.region;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _scroll.hasClients) {
            _scroll.jumpTo(_scroll.position.maxScrollExtent);
          }
        });
      },
      builder: (context, state) {
        final c = context.read<SelectionToolsCubit>();
        final colors = Theme.of(context).colorScheme;
        void send() {
          final text = _input.text.trim();
          if (text.isNotEmpty && !state.busy) {
            c.send(text);
            _input.clear();
          }
        }

        return CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): widget.onClose,
          },
          child: Focus(
            autofocus: true,
            child: Material(
              elevation: 16,
              color: widget.liquidGlass ? Colors.transparent : colors.surface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
                side: widget.speaking
                    ? BorderSide.none
                    : BorderSide(color: colors.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: _SpeechGlassSurface(
                enabled: widget.liquidGlass,
                radius: 12,
                child: Column(
                  children: [
                    GestureDetector(
                      onPanUpdate: (details) => widget.onDrag(details.delta),
                      behavior: HitTestBehavior.opaque,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 4, 4, 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.speaking
                                    ? widget.title
                                    : Platform.isWindows
                                    ? 'Codex'
                                    : 'Hỏi AI · ChatGPT',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            StudipheIconButton(
                              liquidGlass: widget.liquidGlass,
                              tooltip: 'Đóng',
                              onPressed: widget.onClose,
                              icon: const Icon(Icons.close, size: 18),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    Container(
                      width: double.infinity,
                      constraints: BoxConstraints(
                        maxHeight: math.min(76, bounds.maxHeight * .18),
                      ),
                      margin: const EdgeInsets.all(12),
                      padding: const EdgeInsets.only(left: 10),
                      decoration: BoxDecoration(
                        border: Border(
                          left: BorderSide(color: colors.primary, width: 3),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              child: Text(
                                widget.text,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: colors.onSurface,
                                ),
                              ),
                            ),
                          ),
                          if (widget.speaking)
                            StudipheIconButton(
                              liquidGlass: widget.liquidGlass,
                              tooltip: 'Nghe mẫu cả câu',
                              onPressed: state.recording || state.busy
                                  ? null
                                  : () => _speak(widget.text),
                              icon: const Icon(
                                Icons.volume_up_outlined,
                                size: 21,
                              ),
                            ),
                        ],
                      ),
                    ),
                    if (state.busy) const LinearProgressIndicator(minHeight: 2),
                    Expanded(
                      child: SingleChildScrollView(
                        controller: _scroll,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        child: widget.speaking
                            ? state.score == null
                                  ? Text(
                                      state.recording
                                          ? 'Đang ghi · ${state.seconds}/30 giây'
                                          : 'Đọc đoạn đã chọn để nhận điểm phát âm và lỗi từng từ.',
                                      style: const TextStyle(fontSize: 13),
                                    )
                                  : _ScoreView(
                                      state.score!,
                                      onSpeak: state.recording || state.busy
                                          ? null
                                          : _speak,
                                    )
                            : Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (state.messages.isEmpty)
                                    Text(
                                      Platform.isWindows
                                          ? 'Dùng phiên Codex đã đăng nhập trong VS Code. Hỏi về nghĩa, ngữ pháp hoặc cách dùng đoạn đã chọn.'
                                          : 'Dùng tài khoản ChatGPT đã đăng nhập trong ứng dụng. Codex CLI cục bộ chỉ có trên Windows.',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  for (final message in state.messages)
                                    Container(
                                      margin: EdgeInsets.only(
                                        left: message.user ? 24 : 0,
                                        bottom: 16,
                                      ),
                                      padding: message.user
                                          ? const EdgeInsets.all(10)
                                          : EdgeInsets.zero,
                                      decoration: message.user
                                          ? BoxDecoration(
                                              color: colors
                                                  .surfaceContainerHighest,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            )
                                          : null,
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            message.user
                                                ? 'Bạn'
                                                : Platform.isWindows
                                                ? 'Codex'
                                                : 'AI',
                                            style: TextStyle(
                                              fontSize: 11,
                                              color: colors.onSurfaceVariant,
                                            ),
                                          ),
                                          const SizedBox(height: 5),
                                          MarkdownBody(
                                            selectable: true,
                                            imageBuilder: (uri, title, alt) =>
                                                Text(alt ?? uri.toString()),
                                            data:
                                                message.text.isEmpty &&
                                                    state.busy
                                                ? 'Đang suy nghĩ…'
                                                : message.text,
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                      ),
                    ),
                    if (state.error.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Text(
                          state.error,
                          style: TextStyle(color: colors.error, fontSize: 12),
                        ),
                      ),
                    if (widget.speaking)
                      Flexible(
                        flex: 0,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: math.min(260, bounds.maxHeight * .48),
                          ),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (!Platform.isIOS && !Platform.isAndroid)
                                  Row(
                                    children: [
                                      Expanded(
                                        child:
                                            StudipheDropdownButtonFormField<
                                              String
                                            >(
                                              liquidGlass: widget.liquidGlass,
                                              key: ValueKey(
                                                '${state.deviceId}/${state.inputs.map((d) => d.id).join(',')}',
                                              ),
                                              initialValue: state.deviceId,
                                              isExpanded: true,
                                              decoration: const InputDecoration(
                                                labelText: 'Microphone',
                                              ),
                                              items: [
                                                const DropdownMenuItem(
                                                  value: '',
                                                  child: Text('Mic mặc định'),
                                                ),
                                                for (final device
                                                    in state.inputs)
                                                  DropdownMenuItem(
                                                    value: device.id,
                                                    child: Text(
                                                      device.label.isEmpty
                                                          ? device.id
                                                          : device.label,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                              ],
                                              onChanged:
                                                  state.busy ||
                                                      state.recording ||
                                                      state.loadingInputs
                                                  ? null
                                                  : (id) =>
                                                        c.selectInput(id ?? ''),
                                            ),
                                      ),
                                      StudipheIconButton(
                                        liquidGlass: widget.liquidGlass,
                                        tooltip: 'Làm mới danh sách mic',
                                        onPressed:
                                            state.busy ||
                                                state.recording ||
                                                state.loadingInputs
                                            ? null
                                            : c.refreshInputs,
                                        icon: state.loadingInputs
                                            ? const SizedBox(
                                                width: 18,
                                                height: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                      strokeWidth: 2,
                                                    ),
                                              )
                                            : const Icon(Icons.refresh),
                                      ),
                                    ],
                                  ),

                                _SpeechGlassSurface(
                                  enabled: widget.liquidGlass,
                                  radius: 12,
                                  child: FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: widget.liquidGlass
                                          ? Colors.transparent
                                          : null,
                                      foregroundColor: colors.onSurface,
                                      side: widget.liquidGlass
                                          ? BorderSide.none
                                          : null,
                                    ),
                                    onPressed: state.busy
                                        ? null
                                        : state.recording
                                        ? c.assess
                                        : () async {
                                            await _tts.stop();
                                            if (mounted) await c.record();
                                          },
                                    icon: Icon(
                                      state.recording ? Icons.stop : Icons.mic,
                                    ),
                                    label: Text(
                                      state.recording
                                          ? 'Dừng và chấm · ${state.seconds}s'
                                          : 'Bắt đầu ghi',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      Container(
                        margin: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          border: Border.all(color: colors.outlineVariant),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          children: [
                            TextField(
                              controller: _input,
                              minLines: 1,
                              maxLines: 3,
                              style: const TextStyle(fontSize: 14),
                              decoration: const InputDecoration(
                                hintText: 'Hỏi về đoạn đã chọn…',
                                border: InputBorder.none,
                                isDense: true,
                              ),
                              onSubmitted: (_) => send(),
                            ),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    Platform.isWindows
                                        ? 'Codex · phiên trên máy'
                                        : 'ChatGPT · phiên trong app',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: colors.onSurfaceVariant,
                                    ),
                                  ),
                                ),
                                if (state.busy)
                                  StudipheIconButton(
                                    liquidGlass: widget.liquidGlass,
                                    tooltip: 'Dừng',
                                    onPressed: c.stop,
                                    icon: const Icon(Icons.stop, size: 20),
                                  )
                                else
                                  StudipheIconButton(
                                    liquidGlass: widget.liquidGlass,
                                    tooltip: 'Gửi',
                                    onPressed: send,
                                    icon: const Icon(
                                      Icons.arrow_upward,
                                      size: 20,
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    ),
  );
}

class _ScoreView extends StatelessWidget {
  final SpeechScore score;
  final void Function(String)? onSpeak;
  const _ScoreView(this.score, {this.onSpeak});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        '${score.overall.round()}/100',
        style: const TextStyle(
          fontSize: 36,
          fontWeight: FontWeight.w800,
          color: Color(0xFF168445),
        ),
      ),
      const Text(
        'Điểm phát âm Pronunciada · thang 0–100',
        style: TextStyle(fontSize: 11),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 12,
        runSpacing: 6,
        children: [
          Text('Chính xác: ${score.accuracy.round()}%'),
          Text(
            score.fluencyAvailable
                ? 'Trôi chảy: ${score.fluency.round()}%'
                : 'Trôi chảy: chưa có điểm từ model',
          ),
          Text('Đầy đủ: ${score.completeness.round()}%'),
        ],
      ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          for (final word in score.words)
            Tooltip(
              message: '${word.error} · ${word.accuracy.round()}%',
              child: InkWell(
                onTap: onSpeak == null ? null : () => onSpeak!(word.word),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color:
                        (word.accuracy >= 80
                                ? const Color(0xFF168445)
                                : Colors.red)
                            .withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: Text(
                    '${word.word}${word.accuracy >= 80 ? '' : ' !'} ${word.accuracy.round()}%',
                    style: TextStyle(
                      fontSize: 12,
                      color: word.accuracy >= 80
                          ? const Color(0xFF168445)
                          : Colors.red,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      if (score.details.isNotEmpty)
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          shape: const Border(),
          collapsedShape: const Border(),
          title: const Text(
            'Phân tích chi tiết',
            style: TextStyle(fontSize: 13),
          ),
          children: [
            for (final line in score.details)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SelectableText(
                    line,
                    style: const TextStyle(fontSize: 12, height: 1.5),
                  ),
                ),
              ),
          ],
        ),
    ],
  );
}

class _SpeechGlassSurface extends StatelessWidget {
  final bool enabled;
  final Widget child;
  final double radius;
  const _SpeechGlassSurface({
    required this.enabled,
    required this.child,
    this.radius = 20,
  });
  @override
  Widget build(BuildContext context) => enabled
      ? StudipheGlassSurface(
          quality: glass.GlassQuality.standard,
          shape: glass.LiquidRoundedSuperellipse(borderRadius: radius),
          color: Theme.of(context).colorScheme.surface.withValues(alpha: .60),
          child: child,
        )
      : child;
}
