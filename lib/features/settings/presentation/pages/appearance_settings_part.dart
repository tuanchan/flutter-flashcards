part of flutterflashcard_main;

const liquidGlassReferences = <String, String>{
  'Wanderlust':
      'https://github.com/sdegenaar/liquid_glass_widgets/tree/main/example/showcase',
  'Apple Messages Clone':
      'https://github.com/sdegenaar/liquid_glass_widgets/tree/main/example/lib/apple_messages',
  'Apple News Clone':
      'https://github.com/sdegenaar/liquid_glass_widgets/tree/main/example/lib/apple_news',
  'OpenTranscribe': 'https://github.com/theiskaa/opentranscribe',
  'Meloplay': 'https://github.com/ShokhrukhbekYuldoshev/Meloplay',
  'Chameleon': 'https://github.com/souravkaushik-dev/chameleon',
  'Liquid Glass Widgets · GitHub (ưu tiên)':
      'https://github.com/sdegenaar/liquid_glass_widgets',
  'Liquid Glass Widgets · pub.dev':
      'https://pub.dev/packages/liquid_glass_widgets',
  'Liquid Glass Renderer': 'https://pub.dev/packages/liquid_glass_renderer',
  'Native Liquid Glass':
      'https://github.com/tienanh306201z/native_liquid_glass',
  'Liquid Glass Easy': 'https://github.com/AhmeedGamil/liquid_glass_easy',
  'Apple Human Interface Guidelines':
      'https://developer.apple.com/design/human-interface-guidelines/',
  'Apple Liquid Glass':
      'https://developer.apple.com/documentation/technologyoverviews/liquid-glass',
};

class AppearanceSettings extends StatefulWidget {
  const AppearanceSettings({super.key});
  @override
  State<AppearanceSettings> createState() => _AppearanceSettingsState();
}

class _AppearanceSettingsState extends State<AppearanceSettings> {
  bool _saving = false;
  Future<void> _save(String key, String value) async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      await AppSettingsStore.setString(key, value);
      if (!mounted) return;
      await AppColors.load(context: context);
      AppThemeController.instance.bump();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Observe appearance changes for legacy explicit styles.
    final colors = AiUiColors(AppColors.activeIsDark);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSurface(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: colors.panel,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: colors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Giao diện',
                style: TextStyle(
                  color: colors.text,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    icon: Icon(Icons.light_mode_outlined),
                    label: Text('Trắng'),
                  ),
                  ButtonSegment(
                    value: true,
                    icon: Icon(Icons.dark_mode_outlined),
                    label: Text('Đen'),
                  ),
                ],
                selected: {AppColors.activeIsDark},
                onSelectionChanged: _saving
                    ? null
                    : (value) => _save(
                        'appearance.themeMode',
                        value.first ? 'dark' : 'light',
                      ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Liquid Glass',
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  glass.GlassSwitch(
                    activeColor: AppUi.primary,
                    value: AppAppearance.liquidGlass,
                    onChanged: _saving
                        ? null
                        : (value) =>
                              _save('appearance.liquidGlass', value.toString()),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}
