part of flutterflashcard_main;

extension SettingsPageStatePart01 on _SettingsPageState {
  Widget _buildSettingsPagePage(BuildContext context) {
    return Theme(
      data: AppUi.theme(context, AiUiColors(AppColors.activeIsDark)),
      child: appScaffold(
        backgroundColor: Color(0xff000000),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(16, 14, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    this._roundIconButton(
                      icon: Icons.arrow_back_rounded,
                      onTap: () => Navigator.pop(context, true),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: AppText(
                        'CÀI ĐẶT',
                        style: TextStyle(
                          color: Color(0xfff8fbff),
                          fontSize: 24,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 18),
                glass.GlassSegmentedControl(
                  selectedIndex: appearanceTab,
                  onSegmentSelected: (index) =>
                      setState(() => appearanceTab = index),
                  segments: const [
                    glass.GlassSegment(label: 'CÀI ĐẶT CHUNG'),
                    glass.GlassSegment(label: 'LIQUID GLASS'),
                  ],
                ),
                const SizedBox(height: 16),
                AppActivityTransition(
                  key: ValueKey(appearanceTab),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                if (appearanceTab == 1) const AppearanceSettings(),
                if (appearanceTab == 0) ...[
                  const ChatGptSettingsCard(),
                  const SizedBox(height: 16),
                  this._sectionCard(
                    title: 'Gemini API Key',
                    icon: Icons.key_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: geminiApiKeyController,
                          obscureText: !showGeminiApiKey,
                          style: TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w800,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Nhập API key Gemini',
                            hintStyle: TextStyle(
                              color: AiUiColors(AppColors.activeIsDark).muted,
                            ),
                            filled: true,
                            fillColor: AppAppearance.controlFill,
                            prefixIcon: Padding(
                              padding: EdgeInsets.all(12),
                              child: geminiColorIcon(size: 20),
                            ),
                            suffixIcon: StudipheIconButton(
                              liquidGlass: AppAppearance.liquidGlass,
                              onPressed: () => setState(
                                () => showGeminiApiKey = !showGeminiApiKey,
                              ),
                              icon: AppIcon(
                                showGeminiApiKey
                                    ? Icons.visibility_off_rounded
                                    : Icons.visibility_rounded,
                                color: AiUiColors(AppColors.activeIsDark).muted,
                              ),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: AiUiColors(
                                  AppColors.activeIsDark,
                                ).border,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: Color(0xff9ab9ff),
                                width: 1.2,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: 12),
                        StudipheDropdownButtonFormField<String>(
                          liquidGlass: AppAppearance.liquidGlass,
                          value: selectedGeminiModel,
                          dropdownColor: AppAppearance.menuFill,
                          borderRadius: BorderRadius.circular(12),
                          icon: AppIcon(
                            Icons.keyboard_arrow_down_rounded,
                            color: AiUiColors(AppColors.activeIsDark).muted,
                          ),
                          style: TextStyle(
                            color: AppColors.text,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            filled: true,
                            fillColor: AppAppearance.controlFill,
                            prefixIcon: AppIcon(
                              Icons.psychology_outlined,
                              color: AiUiColors(AppColors.activeIsDark).muted,
                              size: 20,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: AiUiColors(
                                  AppColors.activeIsDark,
                                ).border,
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide(
                                color: Color(0xff9ab9ff),
                                width: 1.2,
                              ),
                            ),
                          ),
                          items: geminiModels.map((String model) {
                            return AppDropdownMenuItem<String>(
                              value: model,
                              child: AppText(model),
                            );
                          }).toList(),
                          onChanged: (String? newValue) async {
                            if (newValue == null) return;
                            setState(() {
                              selectedGeminiModel = newValue;
                            });
                            await AppSettingsStore.setString(
                              GeminiFlashLiteClient.modelSettingKey,
                              newValue,
                            );
                          },
                        ),
                        SizedBox(height: 10),
                        AppText(
                          geminiKeyMessage,
                          style: TextStyle(
                            color: Color(0xff91a0bd),
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: this._actionButton(
                                text: 'Lưu key',
                                icon: Icons.save_rounded,
                                color: Color(0xff8ee88b),
                                onTap: this.saveGeminiApiKey,
                              ),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: this._actionButton(
                                text: 'Lấy key',
                                icon: Icons.open_in_new_rounded,
                                color: Color(0xfff5c400),
                                onTap: this.openGeminiApiKeyPage,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 14),
                  this._buildAccountSection(),
                ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> loadSettings() async {
    final mode =
        await AppSettingsStore.getString('appearance.themeMode') ?? 'light';
    final geminiApiKey =
        await AppSettingsStore.getString(
          GeminiFlashLiteClient.apiKeySettingKey,
        ) ??
        '';
    final geminiModel =
        await AppSettingsStore.getString(
          GeminiFlashLiteClient.modelSettingKey,
        ) ??
        GeminiFlashLiteClient.defaultModel;
    if (!mounted) return;
    setState(() {
      themeMode = mode;
      geminiApiKeyController.text = geminiApiKey;
      selectedGeminiModel = geminiModel;
    });
  }

  Future<void> changeThemeMode(String value) async {
    await AppSettingsStore.setString('appearance.themeMode', value);
    await AppColors.load(context: context);
    AppThemeController.instance.bump();
    if (!mounted) return;
    setState(() => themeMode = value);
  }

  Future<void> openGeminiApiKeyPage() async {
    try {
      final opened = await launchUrl(
        _geminiApiKeyUri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        setState(() => geminiKeyMessage = 'Không mở được trang lấy key Gemini');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => geminiKeyMessage = 'Không mở được trang lấy key Gemini');
    }
  }

  Future<void> saveGeminiApiKey() async {
    final key = geminiApiKeyController.text.trim();
    await AppSettingsStore.setString(
      GeminiFlashLiteClient.apiKeySettingKey,
      key,
    );
    if (!mounted) return;
    setState(() {
      geminiKeyMessage = key.isEmpty
          ? 'Đã xoá key riêng, quay về API key mặc định'
          : 'Đã lưu API key Gemini';
    });
  }

  Widget _roundIconButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: SizedBox(
        width: 40,
        height: 40,
        child: AppIcon(icon, color: Color(0xfff8fbff), size: 24),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return AppSurface(
      width: double.infinity,
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color(0xff07090d),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Color(0xff202634), width: 1.0),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            title,
            style: TextStyle(
              color: Color(0xfff8fbff),
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _actionButton({
    required String text,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return AppAiButton(
      text: text,
      onTap: onTap,
      colors: AiUiColors.of(context),
    );
  }
}
