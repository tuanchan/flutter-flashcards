part of flutterflashcard_main;

class AppAi {
  static final useChatGpt = ValueNotifier<bool>(false);
  static String get name => useChatGpt.value ? 'ChatGPT' : 'Gemini';
  static Future<void> load() async {
    useChatGpt.value =
        await AppSettingsStore.getString('ai.provider') == 'chatgpt';
  }

  static Future<void> select(bool gpt) async {
    await AppSettingsStore.setString('ai.provider', gpt ? 'chatgpt' : 'gemini');
    useChatGpt.value = gpt;
  }

  static Future<String> gptModel() async =>
      await AppSettingsStore.getString('ai.chatgpt.model') ?? '';
  static Future<String> generateText(
    String prompt, {
    int maxOutputTokens = 900,
    String? responseMimeType,
  }) async {
    if (!useChatGpt.value)
      return GeminiFlashLiteClient.generateText(
        prompt,
        maxOutputTokens: maxOutputTokens,
        responseMimeType: responseMimeType,
      );
    return ChatGptClient.instance.text(
      model: await gptModel(),
      prompt: responseMimeType == 'application/json'
          ? '$prompt\nChỉ trả JSON hợp lệ, không dùng Markdown code fence.'
          : prompt,
      maxOutputTokens: maxOutputTokens,
    );
  }
}

Widget aiProviderIcon({double size = 21, Color? color}) =>
    ValueListenableBuilder<bool>(
      valueListenable: AppAi.useChatGpt,
      builder: (context, gpt, _) => gpt
          ? SvgPicture.asset(
              'assets/icon/openai.svg',
              width: size,
              height: size,
              colorFilter: ColorFilter.mode(
                color ?? AiUiColors.of(context).text,
                BlendMode.srcIn,
              ),
              semanticsLabel: 'ChatGPT',
            )
          : geminiColorIcon(size: size),
    );

/// Follow the actual screen surface, including legacy screens with fixed themes.
class AiUiColors {
  final bool dark;
  const AiUiColors(this.dark);
  factory AiUiColors.of(BuildContext context) {
    Color? surface;
    context.visitAncestorElements((element) {
      final widget = element.widget;
      Color? candidate;
      if (widget is DecoratedBox && widget.decoration is BoxDecoration) {
        candidate = (widget.decoration as BoxDecoration).color;
      } else if (widget is ColoredBox) {
        candidate = widget.color;
      } else if (widget is Material) {
        candidate = widget.color;
      } else if (widget is Scaffold) {
        candidate = widget.backgroundColor;
      }
      if (candidate != null && candidate.a > .8) {
        surface = candidate;
        return false;
      }
      return true;
    });
    final background =
        surface ??
        Scaffold.maybeOf(context)?.widget.backgroundColor ??
        Theme.of(context).scaffoldBackgroundColor;
    return AiUiColors(background.computeLuminance() < .35);
  }
  Color get panel => dark ? const Color(0xff07090d) : const Color(0xffffffff);
  Color get panel2 => dark ? const Color(0xff10141c) : const Color(0xfff7f9fc);
  Color get text => dark ? const Color(0xfff8fbff) : const Color(0xff183153);
  Color get muted => dark ? const Color(0xff91a0bd) : const Color(0xff58677e);
  Color get border => dark ? const Color(0xff202634) : const Color(0xff94a3b8);
  Color get blue => dark ? const Color(0xff9ab9ff) : const Color(0xff295aa8);
  Color get red => dark ? const Color(0xffff9f9f) : const Color(0xffae263e);
  ColorScheme get scheme => ColorScheme.fromSeed(
    seedColor: blue,
    brightness: dark ? Brightness.dark : Brightness.light,
    surface: panel,
    onSurface: text,
    onSurfaceVariant: muted,
    outline: border,
  );
}

class AppAiButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final AiUiColors colors;
  const AppAiButton({
    super.key,
    required this.text,
    required this.onTap,
    required this.colors,
  });
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        height: 48,
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: colors.panel2,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: colors.border),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: onTap == null ? colors.muted : colors.text,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    ),
  );
}

class _PopupTutorRepository implements TutorRepository {
  bool _cancelled = false;
  @override
  Stream<String> ask(String prompt) async* {
    _cancelled = false;
    final result = await AppAi.generateText(prompt, maxOutputTokens: 3000);
    if (!_cancelled) yield result;
  }

  @override
  void cancel() => _cancelled = true;
}

Future<void> showReadingPractice(BuildContext context, String text,
    {String languageCode = 'en'}) async {
  final colors = AiUiColors.of(context);
  final tutor = _PopupTutorRepository();
  final cubit = SelectionToolsCubit(
    ask: AskTutor(tutor),
    speech: SpeechPractice(
      LocalSpeechRepository(
        languageCode: languageCode,
        storage: const FlutterSecureStorage(),
        recorder: AudioRecorder(),
      ),
    ),
    selectedText: text,
    contextText: text,
    disposeTutor: tutor.cancel,
  );
  unawaited(cubit.initialize());
  try {
    await showDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(8),
        child: SizedBox(
          width: 430,
          height: 520,
          child: Theme(
            data: ThemeData.from(colorScheme: colors.scheme),
            child: PronunciationPopup(
              languageCode: languageCode,
              text: text,
              cubit: cubit,
              onClose: () => Navigator.pop(dialogContext),
            ),
          ),
        ),
      ),
    );
  } finally {
    await cubit.close();
  }
}
