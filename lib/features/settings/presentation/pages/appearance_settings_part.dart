part of flutterflashcard_main;

const liquidGlassReferences = <String, String>{
  'Apple Music':
      'https://github.com/sdegenaar/liquid_glass_widgets/tree/main/example/lib/apple_music',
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

  Widget _glassSlider(String key, String label, double min, double max) {
    final value = StudipheGlassTuning.get(key).clamp(min, max).toDouble();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$label: ${value.toStringAsFixed(2)}'),
        Slider(
          value: value,
          min: min,
          max: max,
          onChanged: _saving
              ? null
              : (next) => setState(() {
                  StudipheGlassTuning.values[key] = next;
                }),
          onChangeEnd: (next) =>
              _save('appearance.glass.$key', next.toString()),
        ),
      ],
    );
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
              if (AppAppearance.liquidGlass) ...[
                const SizedBox(height: 28),
                const Text(
                  'Thông số chung cho nút Liquid Glass',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Tiêu chuẩn')),
                    ButtonSegment(value: true, label: Text('Apple Music')),
                  ],
                  selected: {StudipheGlassTuning.get('premium') == 1},
                  onSelectionChanged: _saving
                      ? null
                      : (values) => _save(
                          'appearance.glass.premium',
                          values.first ? '1' : '0',
                        ),
                ),
                const SizedBox(height: 12),
                _GlassButtonPreview(),
                const SizedBox(height: 16),
                _glassSlider('thickness', 'Độ dày thân kính', 0, 40),
                _glassSlider('blur', 'Độ mờ', 0, 30),
                _glassSlider('refractiveIndex', 'Chiết suất khúc xạ', 1, 2),
                _glassSlider('rimWidth', 'Độ rộng viền khúc xạ (px)', 0, 8),
                _glassSlider('ambientRim', 'Độ sáng viền kính', 0, 1),
                const Text(
                  'Viền sáng và vùng khúc xạ là hai hiệu ứng khác nhau. Trên Windows, ảnh xem trước dùng phép khúc xạ ảnh riêng; các nút khác vẫn dùng renderer dự phòng của thư viện.',
                  style: TextStyle(fontSize: 12),
                ),
                const SizedBox(height: 12),
                _glassSlider('lightIntensity', 'Ánh sáng', 0, 2),
                _glassSlider('glowIntensity', 'Độ phát sáng', 0, 1),
                _glassSlider('saturation', 'Độ bão hòa', 0, 2),
                _glassSlider('stretch', 'Độ đàn hồi khi nhấn', 0, 1),
                _glassSlider('radius', 'Bo góc nút', 8, 40),
                AppTextButton(
                  onPressed: _saving
                      ? null
                      : () async {
                          for (final entry
                              in StudipheGlassTuning.defaults.entries) {
                            await AppSettingsStore.setString(
                              'appearance.glass.${entry.key}',
                              entry.value.toString(),
                            );
                          }
                          if (!mounted) return;
                          await AppAppearance.load();
                          AppThemeController.instance.bump();
                          if (mounted) setState(() {});
                        },
                  child: const Text('Khôi phục mặc định'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

const _glassPreviewArtwork = '''
<svg xmlns="http://www.w3.org/2000/svg" width="640" height="440" viewBox="0 0 640 440">
  <defs>
    <linearGradient id="sky" x2="0" y2="1">
      <stop stop-color="#153568"/><stop offset=".55" stop-color="#a560b4"/>
      <stop offset="1" stop-color="#ffc58a"/>
    </linearGradient>
    <linearGradient id="lake" x2="1" y2="1">
      <stop stop-color="#45d9cf"/><stop offset=".48" stop-color="#23769b"/>
      <stop offset="1" stop-color="#182c67"/>
    </linearGradient>
  </defs>
  <path fill="url(#sky)" d="M0 0h640v440H0z"/>
  <circle cx="468" cy="110" r="48" fill="#ffe3a8"/>
  <path d="M0 260 130 90 267 264 365 147 548 280 640 180V440H0z" fill="#5862a3"/>
  <path d="m65 175 65-85 69 88-61-30-29 30z" fill="#e4e8f6"/>
  <path d="M0 307 172 204 296 313 468 224 640 293V440H0z" fill="#253e65"/>
  <path d="M0 302q160-30 320 0t320 0v138H0z" fill="url(#lake)"/>
  <g fill="none" stroke="#b5f3e5" stroke-width="3" opacity=".6">
    <path d="M36 326h145m61 0h74m86 0h190M92 351h180m58 0h184M20 380h190m71 0h244M132 408h119m44 0h288"/>
  </g>
  <path d="m0 440 0-90 38-33 23 45 41-23 32 101m506 0v-96l-32-43-28 61-31-17-26 95" fill="#132e43"/>
</svg>
''';

class _GlassButtonPreview extends StatefulWidget {
  @override
  State<_GlassButtonPreview> createState() => _GlassButtonPreviewState();
}

class _GlassButtonPreviewState extends State<_GlassButtonPreview> {
  Offset _position = const Offset(.5, .5);
  ui.Image? _backdrop;
  bool _loadingBackdrop = false;
  late final Widget _artwork = RepaintBoundary(
    child: SvgPicture.string(_glassPreviewArtwork, fit: BoxFit.cover),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadingBackdrop && !ui.ImageFilter.isShaderFilterSupported) {
      _loadingBackdrop = true;
      unawaited(_loadBackdrop());
    }
  }

  Future<void> _loadBackdrop() async {
    try {
      final info = await vg.loadPicture(
        SvgStringLoader(_glassPreviewArtwork),
        context,
      );
      ui.Image image;
      try {
        image = await info.picture.toImage(640, 440);
      } finally {
        info.picture.dispose();
      }
      if (!mounted) {
        image.dispose();
        return;
      }
      setState(() => _backdrop = image);
    } catch (error) {
      debugPrint('GLASS PREVIEW BACKDROP: $error');
    }
  }

  @override
  void dispose() {
    _backdrop?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text('Kéo nút trong ảnh để xem hiệu ứng kính.'),
      const SizedBox(height: 8),
      // A drag in this sandbox must not trigger the page's pull-to-refresh.
      StudiphePressFeedback(
        enabled: false,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 220,
            width: double.infinity,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = math.min(
                  156.0,
                  math.max(0.0, constraints.maxWidth - 16),
                );
                const height = 48.0;
                final maxX = math.max(0.0, constraints.maxWidth - width - 16);
                const maxY = 220.0 - height - 16;
                final origin = Offset(
                  8 + _position.dx * maxX,
                  8 + _position.dy * maxY,
                );
                return Stack(
                  clipBehavior: Clip.hardEdge,
                  children: [
                    Positioned.fill(child: _artwork),
                    Positioned(
                      left: 8 + _position.dx * maxX,
                      top: 8 + _position.dy * maxY,
                      child: Semantics(
                        hint: 'Kéo để di chuyển trong ảnh',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onPanUpdate: (details) => setState(() {
                            _position = Offset(
                              maxX == 0
                                  ? 0
                                  : (_position.dx + details.delta.dx / maxX)
                                        .clamp(0.0, 1.0)
                                        .toDouble(),
                              (_position.dy + details.delta.dy / maxY)
                                  .clamp(0.0, 1.0)
                                  .toDouble(),
                            );
                          }),
                          child: CustomPaint(
                            painter: _backdrop == null
                                ? null
                                : _GlassPreviewRefractionPainter(
                                    image: _backdrop!,
                                    stageSize: Size(constraints.maxWidth, 220),
                                    origin: origin,
                                    rimWidth: StudipheGlassTuning.get(
                                      'rimWidth',
                                    ),
                                    thickness: StudipheGlassTuning.get(
                                      'thickness',
                                    ),
                                    refractiveIndex: StudipheGlassTuning.get(
                                      'refractiveIndex',
                                    ),
                                    radius: StudipheGlassTuning.get('radius'),
                                  ),
                            child: StudipheGlassButton(
                              width: width,
                              height: height,
                              color: Colors.white.withValues(alpha: .10),
                              onTap: () {},
                              child: const Text(
                                'Xem trước nút',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                  shadows: [
                                    Shadow(
                                      color: Colors.black54,
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    ],
  );
}

// This sandbox knows its backdrop image, so Skia can refract the actual image
// without unsupported backdrop shader filters or screenshots of the whole app.
class _GlassPreviewRefractionPainter extends CustomPainter {
  final ui.Image image;
  final Size stageSize;
  final Offset origin;
  final double rimWidth, thickness, refractiveIndex, radius;
  _GlassPreviewRefractionPainter({
    required this.image,
    required this.stageSize,
    required this.origin,
    required this.rimWidth,
    required this.thickness,
    required this.refractiveIndex,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || stageSize.isEmpty || rimWidth <= 0) return;
    final r = radius.clamp(0.0, size.shortestSide / 2).toDouble();
    final shape = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(r),
    );
    final fit = applyBoxFit(
      BoxFit.cover,
      Size(image.width.toDouble(), image.height.toDouble()),
      stageSize,
    );
    final source = Alignment.center.inscribe(
      fit.source,
      Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
    );
    final positions = <Offset>[], texture = <Offset>[];
    final indices = <int>[];
    final columns = (size.width / 2).ceil().clamp(1, 160).toInt();
    final rows = (size.height / 2).ceil().clamp(1, 80).toInt();
    final half = Offset(size.width / 2, size.height / 2);
    final band = rimWidth.clamp(0.0, size.shortestSide / 2).toDouble();
    for (var y = 0; y <= rows; y++) {
      for (var x = 0; x <= columns; x++) {
        final point = Offset(size.width * x / columns, size.height * y / rows);
        final relative = point - half;
        final q = Offset(
          relative.dx.abs() - half.dx + r,
          relative.dy.abs() - half.dy + r,
        );
        final outside = Offset(math.max(q.dx, 0), math.max(q.dy, 0));
        final distance =
            outside.distance + math.min(math.max(q.dx, q.dy), 0) - r;
        final depth = -distance;
        Offset normal;
        if (outside.distance > .0001) {
          normal =
              Offset(
                outside.dx * relative.dx.sign,
                outside.dy * relative.dy.sign,
              ) /
              outside.distance;
        } else {
          normal = q.dx > q.dy
              ? Offset(relative.dx.sign, 0)
              : Offset(0, relative.dy.sign);
        }
        final t = (depth / band).clamp(0.0, 1.0);
        final shift = depth >= 0 && depth < band
            ? math.sin(t * math.pi) * (refractiveIndex - 1) * thickness
            : 0.0;
        final sample = origin + point - normal * shift;
        positions.add(point);
        texture.add(
          Offset(
            source.left + sample.dx / stageSize.width * source.width,
            source.top + sample.dy / stageSize.height * source.height,
          ),
        );
        if (x < columns && y < rows) {
          final i = y * (columns + 1) + x;
          indices.addAll([
            i,
            i + 1,
            i + columns + 1,
            i + 1,
            i + columns + 2,
            i + columns + 1,
          ]);
        }
      }
    }
    final vertices = ui.Vertices(
      ui.VertexMode.triangles,
      positions,
      textureCoordinates: texture,
      indices: indices,
    );
    final shader = ui.ImageShader(
      image,
      TileMode.clamp,
      TileMode.clamp,
      Matrix4.identity().storage,
    );
    canvas.save();
    canvas.clipRRect(shape);
    canvas.drawVertices(
      vertices,
      BlendMode.srcOver,
      Paint()
        ..shader = shader
        ..filterQuality = FilterQuality.medium,
    );
    canvas.restore();
    vertices.dispose();
    shader.dispose();
  }

  @override
  bool shouldRepaint(covariant _GlassPreviewRefractionPainter old) =>
      old.image != image ||
      old.stageSize != stageSize ||
      old.origin != origin ||
      old.rimWidth != rimWidth ||
      old.thickness != thickness ||
      old.refractiveIndex != refractiveIndex ||
      old.radius != radius;
}
