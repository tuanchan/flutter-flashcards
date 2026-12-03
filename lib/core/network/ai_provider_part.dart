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
    final inherited = context.dependOnInheritedWidgetOfExactType<AppUi>();
    if (inherited != null) return inherited.colors;
    return AiUiColors(AppColors.activeIsDark);
  }
  Color get panel => dark ? const Color(0xff07090d) : const Color(0xffffffff);
  Color get panel2 => dark ? const Color(0xff10141c) : const Color(0xfff7f9fc);
  Color get text => dark ? const Color(0xfff8fbff) : const Color(0xff183153);
  Color get muted => dark ? const Color(0xff91a0bd) : AppAppearance.lightMuted;
  Color get border => dark ? const Color(0xff202634) : const Color(0xff94a3b8);
  Color get blue => dark ? const Color(0xff9ab9ff) : AppAppearance.lightAction;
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
  Widget build(BuildContext context) => AppAppearance.liquidGlass
      ? ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 88, minHeight: 48),
          child: StudipheGlassButton(
            onTap: onTap ?? () {},
            enabled: onTap != null,
            height: 48,
            shape: const glass.LiquidRoundedSuperellipse(borderRadius: 12),
            quality: glass.GlassQuality.standard,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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
        )
      : Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              height: 48,
              constraints: const BoxConstraints(minWidth: 88),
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

Future<void> showReadingPractice(
  BuildContext context,
  String text, {
  String languageCode = 'en',
  ValueChanged<double>? onPassed,
  ValueChanged<SpeechScore>? onAssessed,
  String title = 'Luyện nói',
}) async {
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
  var passed = false;
  SpeechScore? previousScore;
  final scoreSubscription = cubit.stream.listen((state) {
    if (state.score != null && !identical(previousScore, state.score)) {
      previousScore = state.score;
      onAssessed?.call(state.score!);
    }
    final score = state.score?.overall;
    if (!passed && score != null && score > 73) {
      passed = true;
      onPassed?.call(score);
    }
  });
  try {
    await showAppDialog<void>(
      context: context,
      barrierColor: Colors.black54,
      builder: (dialogContext) => AppDialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(8),
        child: SizedBox(
          width: 430,
          height: 520,
          child: Theme(
            data: AppUi.theme(context, colors),
            child: PronunciationPopup(
              title: title,
              liquidGlass: AppAppearance.liquidGlass,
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
    await scoreSubscription?.cancel();
    await cubit.close();
  }
}
