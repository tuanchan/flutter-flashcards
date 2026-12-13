part of flutterflashcard_main;

/// Shared appearance for legacy pages as well as new glass controls.
class AppAppearance {
  static const lightText = Color(0xff183153);
  static const lightBody = Color(0xff334155);
  static const lightMuted = Color(0xff526079);
  static const lightPlaceholder = Color(0xff64748b);
  static const lightAction = Color(0xff2457d6);
  static const lightPalette = <Color>[
    Color(0xfff5f7ff),
    Color(0xffdce8ff),
    Color(0xffe5defa),
    Color(0xfffce4ec),
    Color(0xfffff8ed),
  ];
  static bool liquidGlass = false;
  static ColorFilter get logoCutout => ColorFilter.matrix(<double>[
    0,
    0,
    0,
    0,
    dark ? 255 : 0,
    0,
    0,
    0,
    0,
    dark ? 255 : 0,
    0,
    0,
    0,
    0,
    dark ? 255 : 0,
    .2126,
    .7152,
    .0722,
    0,
    0,
  ]);
  static Color get controlFill => dark
      ? const Color(0xff141414).withValues(alpha: liquidGlass ? .72 : 1)
      : const Color(0xfff5f7ff).withValues(alpha: liquidGlass ? .52 : 1);
  static Color get menuFill => dark
      ? const Color(0xff141414).withValues(alpha: liquidGlass ? .78 : 1)
      : const Color(0xfff5f7ff).withValues(alpha: liquidGlass ? .82 : 1);
  static const invertImage = ColorFilter.matrix(<double>[
    -1,
    0,
    0,
    0,
    255,
    0,
    -1,
    0,
    0,
    255,
    0,
    0,
    -1,
    0,
    255,
    0,
    0,
    0,
    1,
    0,
  ]);
  static bool get dark => AppColors.activeIsDark;
  static Future<void> load() async {
    liquidGlass =
        await AppSettingsStore.getString('appearance.liquidGlass') == 'true';
    for (final entry in StudipheGlassTuning.defaults.entries) {
      final stored = await AppSettingsStore.getString(
        'appearance.glass.${entry.key}',
      );
      final value = double.tryParse(stored ?? '');
      StudipheGlassTuning.values[entry.key] = value != null && value.isFinite
          ? value
          : entry.value;
    }
  }

  static bool neutral(Color c) {
    final high = math.max(c.r, math.max(c.g, c.b));
    final low = math.min(c.r, math.min(c.g, c.b));
    return high - low < .23;
  }

  static Color ink(Color c) {
    if (!dark && c.a > 0 && c.b > .65 && c.b > c.r * 1.15 && c.g > .35) {
      return lightAction.withValues(alpha: c.a);
    }
    if (c.a == 0 || !neutral(c)) return c;
    final l = c.computeLuminance();
    if (!dark && l > .45) return lightText.withValues(alpha: c.a);
    if (dark && l < .08) return AppColors.text.withValues(alpha: c.a);
    if (!dark && l > .14) return lightMuted.withValues(alpha: c.a);
    return c;
  }

  static Color surface(Color c) {
    if (c.a == 0 || !neutral(c)) return c;
    if (!dark && c.computeLuminance() < .08) {
      return AppColors.panel.withValues(alpha: c.a);
    }
    if (dark && c.computeLuminance() > .75) {
      return AppColors.panel.withValues(alpha: c.a);
    }
    return c;
  }

  static TextStyle? textStyle(TextStyle? s) => s == null
      ? null
      : s.copyWith(
          color: s.color == null ? null : ink(s.color!),
          backgroundColor: s.backgroundColor == null
              ? null
              : surface(s.backgroundColor!),
        );
}

/// Keeps existing layout, constraints and callbacks; adapts only its surface.
class AppSurface extends material.Container {
  // Content panels remain simple; optical glass is explicitly opt-in.
  final bool glassSurface;
  final glass.GlassQuality glassQuality;
  AppSurface({
    super.key,
    this.glassSurface = false,
    this.glassQuality = glass.GlassQuality.standard,
    super.alignment,
    super.padding,
    super.color,
    super.decoration,
    super.foregroundDecoration,
    super.width,
    super.height,
    super.constraints,
    super.margin,
    super.transform,
    super.transformAlignment,
    super.child,
    super.clipBehavior,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context); // Rebuild fixed-color legacy surfaces on theme changes.
    final dropdownHost =
        AppAppearance.liquidGlass &&
        (child is DropdownButtonHideUnderline ||
            child is StudipheDropdownButton);
    final box = decoration is BoxDecoration
        ? decoration as BoxDecoration
        : null;
    final surfaceColor = box?.color ?? color;
    final dialogPanel =
        _AppDialogPanelScope.of(context) && box?.borderRadius != null;
    final useGlass =
        (glassSurface || dialogPanel) &&
        AppAppearance.liquidGlass &&
        box?.borderRadius != null &&
        box?.image == null &&
        box?.gradient == null &&
        (box?.shape ?? BoxShape.rectangle) == BoxShape.rectangle &&
        (surfaceColor == null || surfaceColor.a > 0);
    final adapted = box?.copyWith(
      color: dropdownHost
          ? Colors.transparent
          : box.color == null
          ? null
          : AppAppearance.surface(box.color!),
      border: dropdownHost || dialogPanel
          ? Border.fromBorderSide(BorderSide.none)
          : box.border is Border
          ? Border(
              top: _side((box.border as Border).top),
              bottom: _side((box.border as Border).bottom),
              left: _side((box.border as Border).left),
              right: _side((box.border as Border).right),
            )
          : box.border,
    );
    Widget? content = child;
    if (useGlass) {
      final radius = box?.borderRadius?.resolve(Directionality.of(context));
      content = StudipheGlassSurface(
        shape: glass.LiquidRoundedSuperellipse(
          borderRadius: radius?.topLeft.x ?? 0,
        ),
        quality: glassQuality,
        color: surfaceColor != null && !AppAppearance.neutral(surfaceColor)
            ? surfaceColor.withValues(
                alpha: surfaceColor.a >= .9 ? .86 : surfaceColor.a,
              )
            : (AppAppearance.dark ? Colors.black : Colors.white).withValues(
                alpha: AppAppearance.dark ? .24 : .22,
              ),
        padding: padding,
        child: _AppDialogPanelScope(
          enabled: false,
          child: content ?? const SizedBox.shrink(),
        ),
      );
    }
    return material.Container(
      alignment: alignment,
      padding: useGlass
          ? null
          : dropdownHost
          ? EdgeInsets.zero
          : padding,
      color: useGlass || color == null ? null : AppAppearance.surface(color!),
      decoration: useGlass ? null : adapted ?? decoration,
      foregroundDecoration:
          foregroundDecoration ??
          (useGlass &&
                  !dialogPanel &&
                  box?.border != null &&
                  !_redundantGlassOutline(box?.border)
              ? BoxDecoration(
                  border: adapted?.border,
                  borderRadius: box?.borderRadius,
                )
              : null),
      constraints: constraints,
      margin: margin,
      transform: transform,
      transformAlignment: transformAlignment,
      clipBehavior: useGlass ? Clip.none : clipBehavior,
      child: content,
    );
  }

  // Glass already draws its optical edge. Keep coloured selection/error rings
  // and non-uniform separators, but do not paint a second neutral outline.
  bool _redundantGlassOutline(BoxBorder? border) =>
      border is Border &&
      border.isUniform &&
      AppAppearance.neutral(border.top.color);

  BorderSide _side(BorderSide s) => s.copyWith(
    color: AppAppearance.neutral(s.color)
        ? AiUiColors(AppAppearance.dark).border.withValues(alpha: s.color.a)
        : s.color,
  );
}

class _AppButtonInk extends InheritedWidget {
  final bool preserve;
  const _AppButtonInk({required this.preserve, required super.child});
  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_AppButtonInk>()?.preserve ??
      false;
  @override
  bool updateShouldNotify(_AppButtonInk oldWidget) =>
      oldWidget.preserve != preserve;
}

class AppText extends material.Text {
  const AppText(
    super.data, {
    super.key,
    super.style,
    super.strutStyle,
    super.textAlign,
    super.textDirection,
    super.locale,
    super.softWrap,
    super.overflow,
    super.textScaleFactor,
    super.textScaler,
    super.maxLines,
    super.semanticsLabel,
    super.semanticsIdentifier,
    super.textWidthBasis,
    super.textHeightBehavior,
    super.selectionColor,
  });

  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return material.Text(
      data!,
      style: _AppButtonInk.of(context) ? style : AppAppearance.textStyle(style),
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      // Legacy call sites that specify a scale retain it.
      textScaleFactor: textScaler == null ? textScaleFactor : null,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
      semanticsIdentifier: semanticsIdentifier,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      selectionColor: selectionColor,
    );
  }
}

class AppIcon extends material.Icon {
  const AppIcon(
    super.icon, {
    super.key,
    super.size,
    super.fill,
    super.weight,
    super.grade,
    super.opticalSize,
    super.color,
    super.shadows,
    super.semanticLabel,
    super.textDirection,
    super.applyTextScaling,
    super.blendMode,
  });
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    return material.Icon(
      icon,
      size: size,
      fill: fill,
      weight: weight,
      grade: grade,
      opticalSize: opticalSize,
      color: color == null || _AppButtonInk.of(context)
          ? color
          : AppAppearance.ink(color!),
      shadows: shadows,
      semanticLabel: semanticLabel,
      textDirection: textDirection,
      applyTextScaling: applyTextScaling,
      blendMode: blendMode,
    );
  }
}

/// Returns a real Scaffold so existing ScaffoldState keys keep working.
Widget appScaffold({
  Key? key,
  PreferredSizeWidget? appBar,
  Widget? body,
  Widget? floatingActionButton,
  FloatingActionButtonLocation? floatingActionButtonLocation,
  FloatingActionButtonAnimator? floatingActionButtonAnimator,
  List<Widget>? persistentFooterButtons,
  AlignmentDirectional persistentFooterAlignment =
      AlignmentDirectional.centerEnd,
  Widget? drawer,
  DrawerCallback? onDrawerChanged,
  Widget? endDrawer,
  DrawerCallback? onEndDrawerChanged,
  Widget? bottomNavigationBar,
  Widget? bottomSheet,
  Color? backgroundColor,
  bool? resizeToAvoidBottomInset,
  bool primary = true,
  DragStartBehavior drawerDragStartBehavior = DragStartBehavior.start,
  bool extendBody = false,
  bool extendBodyBehindAppBar = false,
  Color? drawerScrimColor,
  double? drawerEdgeDragWidth,
  bool drawerEnableOpenDragGesture = true,
  bool endDrawerEnableOpenDragGesture = true,
  String? restorationId,
}) => ValueListenableBuilder<int>(
  valueListenable: AppThemeController.instance,
  builder: (context, _, __) => Scaffold(
    key: key,
    appBar: appBar,
    body: body,
    floatingActionButton: floatingActionButton,
    floatingActionButtonLocation: floatingActionButtonLocation,
    floatingActionButtonAnimator: floatingActionButtonAnimator,
    persistentFooterButtons: persistentFooterButtons,
    persistentFooterAlignment: persistentFooterAlignment,
    drawer: drawer,
    onDrawerChanged: onDrawerChanged,
    endDrawer: endDrawer,
    onEndDrawerChanged: onEndDrawerChanged,
    bottomNavigationBar: bottomNavigationBar,
    bottomSheet: bottomSheet,
    backgroundColor: AppAppearance.liquidGlass || !AppAppearance.dark
        ? Colors.transparent
        : Colors.black,
    resizeToAvoidBottomInset: resizeToAvoidBottomInset,
    primary: primary,
    drawerDragStartBehavior: drawerDragStartBehavior,
    extendBody: extendBody,
    extendBodyBehindAppBar: extendBodyBehindAppBar,
    drawerScrimColor: drawerScrimColor,
    drawerEdgeDragWidth: drawerEdgeDragWidth,
    drawerEnableOpenDragGesture: drawerEnableOpenDragGesture,
    endDrawerEnableOpenDragGesture: endDrawerEnableOpenDragGesture,
    restorationId: restorationId,
  ),
);

class AppAppearanceBackdrop extends StatelessWidget {
  final Widget child;
  const AppAppearanceBackdrop({super.key, required this.child});
  @override
  Widget build(BuildContext context) => glass.LiquidGlassWidgets.wrap(
    brightnessResolver: Theme.maybeBrightnessOf,
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (!AppAppearance.dark)
          const RepaintBoundary(
            child: CustomPaint(painter: _PastelMeshPainter()),
          )
        else
          const ColoredBox(color: Colors.black),
        child,
      ],
    ),
  );
}

/// Static, soft mesh: no image downloads, animation, or per-frame blur.
class _PastelMeshPainter extends CustomPainter {
  const _PastelMeshPainter();
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final palette = AppAppearance.lightPalette;
    canvas.drawRect(rect, Paint()..color = palette.first);
    final radius = math.max(size.width * 1.05, size.height * .48);
    const centers = <Offset>[
      Offset(.05, .12),
      Offset(.95, .25),
      Offset(.06, .70),
      Offset(.92, .95),
    ];
    for (var i = 0; i < centers.length; i++) {
      final color = palette[i + 1];
      canvas.drawRect(
        rect,
        Paint()
          ..shader = ui.Gradient.radial(
            Offset(size.width * centers[i].dx, size.height * centers[i].dy),
            radius,
            [color, color.withValues(alpha: .65), color.withValues(alpha: 0)],
            [0, .5, 1],
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_PastelMeshPainter oldDelegate) => false;
}

// Only a popup's outer panel opts into glass automatically. Its fields and
// inner rows retain their own styling and do not mount nested backdrop layers.
class _AppDialogPanelScope extends InheritedWidget {
  final bool enabled;
  const _AppDialogPanelScope({required this.enabled, required super.child});
  static bool of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<_AppDialogPanelScope>()
          ?.enabled ??
      false;
  @override
  bool updateShouldNotify(_AppDialogPanelScope oldWidget) =>
      enabled != oldWidget.enabled;
}

class AppDialog extends material.Dialog {
  const AppDialog({
    super.key,
    super.backgroundColor,
    super.elevation,
    super.shadowColor,
    super.surfaceTintColor,
    super.insetAnimationDuration,
    super.insetAnimationCurve,
    super.insetPadding,
    super.clipBehavior,
    super.shape,
    super.alignment,
    super.child,
    super.semanticsRole,
    super.constraints,
  });
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final transparentHost = backgroundColor?.a == 0;
    final dialogShape =
        shape ??
        Theme.of(context).dialogTheme.shape ??
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(22));
    final glassRadius = dialogShape is RoundedRectangleBorder
        ? dialogShape.borderRadius.resolve(Directionality.of(context)).topLeft.x
        : 22.0;
    final materialShape =
        AppAppearance.liquidGlass &&
            dialogShape is OutlinedBorder &&
            AppAppearance.neutral(dialogShape.side.color)
        ? dialogShape.copyWith(side: BorderSide.none)
        : dialogShape;
    return material.Dialog(
      backgroundColor: AppAppearance.liquidGlass
          ? Colors.transparent
          : backgroundColor == null
          ? null
          : AppAppearance.surface(backgroundColor!),
      elevation: transparentHost ? 0 : elevation,
      shadowColor: transparentHost ? Colors.transparent : shadowColor,
      surfaceTintColor: transparentHost ? Colors.transparent : surfaceTintColor,
      insetAnimationDuration: insetAnimationDuration,
      insetAnimationCurve: insetAnimationCurve,
      insetPadding: insetPadding,
      clipBehavior: clipBehavior,
      // Transparent hosts only position the custom panel. Inheriting the
      // dialog theme's side would paint another border behind that panel.
      shape: transparentHost ? const RoundedRectangleBorder() : materialShape,
      alignment: alignment,
      child: AppAppearance.liquidGlass && backgroundColor?.a != 0
          ? StudipheGlassSurface(
              quality: glass.GlassQuality.standard,
              radius: glassRadius,
              color: AiUiColors(
                AppAppearance.dark,
              ).panel.withValues(alpha: AppAppearance.dark ? .42 : .48),
              child: _AppDialogPanelScope(
                enabled: false,
                child: child ?? const SizedBox.shrink(),
              ),
            )
          : _AppDialogPanelScope(
              enabled: transparentHost,
              child: child ?? const SizedBox.shrink(),
            ),
      semanticsRole: semanticsRole,
      constraints: constraints,
    );
  }
}

class AppAlertDialog extends material.AlertDialog {
  const AppAlertDialog({
    super.key,
    super.icon,
    super.iconPadding,
    super.iconColor,
    super.title,
    super.titlePadding,
    super.titleTextStyle,
    super.content,
    super.contentPadding,
    super.contentTextStyle,
    super.actions,
    super.actionsPadding,
    super.actionsAlignment,
    super.actionsOverflowAlignment,
    super.actionsOverflowDirection,
    super.actionsOverflowButtonSpacing,
    super.buttonPadding,
    super.backgroundColor,
    super.elevation,
    super.shadowColor,
    super.surfaceTintColor,
    super.semanticLabel,
    super.insetPadding,
    super.clipBehavior,
    super.shape,
    super.alignment,
    super.constraints,
    super.scrollable,
  });
  @override
  Widget build(BuildContext context) {
    Theme.of(context);
    final dialog = material.AlertDialog(
      icon: icon,
      iconPadding: iconPadding,
      iconColor: iconColor == null ? null : AppAppearance.ink(iconColor!),
      title: Row(
        children: [
          Expanded(child: title ?? const SizedBox.shrink()),
          IconButton(
            tooltip: 'Đóng',
            icon: const Icon(Icons.close, size: 20),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      titlePadding: titlePadding,
      titleTextStyle: AppAppearance.textStyle(titleTextStyle),
      content: content,
      contentPadding: contentPadding,
      contentTextStyle: AppAppearance.textStyle(contentTextStyle),
      actions: actions,
      actionsPadding: actionsPadding,
      actionsAlignment: actionsAlignment,
      actionsOverflowAlignment: actionsOverflowAlignment,
      actionsOverflowDirection: actionsOverflowDirection,
      actionsOverflowButtonSpacing: actionsOverflowButtonSpacing,
      buttonPadding: buttonPadding,
      backgroundColor: backgroundColor == null
          ? null
          : AppAppearance.surface(backgroundColor!),
      elevation: elevation,
      shadowColor: shadowColor,
      surfaceTintColor: surfaceTintColor,
      semanticLabel: semanticLabel,
      insetPadding: insetPadding,
      clipBehavior: clipBehavior,
      shape: shape,
      alignment: alignment,
      constraints: constraints,
      scrollable: scrollable,
    ).build(context);
    if (!AppAppearance.liquidGlass || dialog is! material.Dialog) return dialog;
    // Reuse Material's layout, padding, scrolling and actions; replace only
    // its dialog surface, so the glass layer follows the popup's actual size.
    return AppDialog(
      backgroundColor: backgroundColor ?? AiUiColors(AppAppearance.dark).panel,
      insetPadding: dialog.insetPadding,
      insetAnimationDuration: dialog.insetAnimationDuration,
      insetAnimationCurve: dialog.insetAnimationCurve,
      clipBehavior: dialog.clipBehavior,
      shape: dialog.shape,
      alignment: dialog.alignment,
      constraints: dialog.constraints,
      semanticsRole: dialog.semanticsRole,
      child: dialog.child,
    );
  }
}

class AppPopupMenuButton<T> extends material.PopupMenuButton<T> {
  final bool glassTrigger;
  const AppPopupMenuButton({
    this.glassTrigger = false,
    super.key,
    required super.itemBuilder,
    super.initialValue,
    super.onOpened,
    super.onSelected,
    super.onCanceled,
    super.tooltip,
    super.elevation,
    super.shadowColor,
    super.surfaceTintColor,
    super.padding,
    super.menuPadding,
    super.child,
    super.borderRadius,
    super.splashRadius,
    super.icon,
    super.iconSize,
    super.offset,
    super.enabled,
    super.shape,
    super.color,
    super.iconColor,
    super.enableFeedback,
    super.constraints,
    super.position,
    super.clipBehavior,
    super.useRootNavigator,
    super.popUpAnimationStyle,
    super.routeSettings,
    super.style,
    super.requestFocus,
  });
  @override
  Color? get color =>
      AppAppearance.liquidGlass ? Colors.transparent : AppAppearance.menuFill;
  @override
  Color? get surfaceTintColor => Colors.transparent;
  @override
  ShapeBorder? get shape => RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
    side: BorderSide(
      color: AiUiColors(AppAppearance.dark).border.withValues(alpha: .5),
    ),
  );
  @override
  Clip get clipBehavior => Clip.antiAlias;
  @override
  PopupMenuButtonState<T> createState() => _AppPopupMenuButtonState<T>();
}

class _AppPopupMenuButtonState<T> extends PopupMenuButtonState<T> {
  @override
  Widget build(BuildContext context) {
    if (!AppAppearance.liquidGlass) return super.build(context);
    final entries = widget.itemBuilder(context);
    return Tooltip(
      message:
          widget.tooltip ?? MaterialLocalizations.of(context).showMenuTooltip,
      child: StudipheDropdownButton<T>(
        glassTrigger: (widget as AppPopupMenuButton<T>).glassTrigger,
        value: widget.initialValue,
        trigger:
            widget.child ??
            widget.icon ??
            Icon(
              Icons.more_vert,
              color: widget.iconColor ?? AppColors.text,
              size: widget.iconSize,
            ),
        onOpened: widget.onOpened,
        onCanceled: widget.onCanceled,
        onChanged: !widget.enabled
            ? null
            : (value) {
                if (value != null) widget.onSelected?.call(value);
              },
        items: [
          for (final entry in entries)
            if (entry is PopupMenuItem<T>)
              material.DropdownMenuItem<T>(
                value: entry.value,
                enabled: entry.enabled,
                onTap: entry.onTap,
                child: entry.child ?? const SizedBox.shrink(),
              )
            else if (entry is PopupMenuDivider)
              StudipheMenuDividerItem<T>(),
        ],
      ),
    );
  }
}

class AppPopupMenuItem<T> extends material.PopupMenuItem<T> {
  const AppPopupMenuItem({
    super.key,
    super.value,
    super.onTap,
    super.enabled,
    super.height,
    super.padding,
    super.textStyle,
    super.labelTextStyle,
    super.mouseCursor,
    required super.child,
  });
  @override
  PopupMenuItemState<T, AppPopupMenuItem<T>> createState() =>
      _AppPopupMenuItemState<T>();
}

class _AppPopupMenuItemState<T>
    extends PopupMenuItemState<T, AppPopupMenuItem<T>> {
  @override
  Widget build(BuildContext context) {
    final content = super.build(context);
    if (!AppAppearance.liquidGlass) return content;
    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: ColoredBox(color: AppAppearance.menuFill, child: content),
      ),
    );
  }
}

class AppDropdownMenuItem<T> extends material.DropdownMenuItem<T> {
  const AppDropdownMenuItem({
    super.key,
    super.onTap,
    super.value,
    super.enabled,
    super.alignment,
    required super.child,
  });
  @override
  Widget build(BuildContext context) {
    final original = super.build(context);
    final content = AppAppearance.dark
        ? original
        : DefaultTextStyle.merge(
            style: const TextStyle(color: AppAppearance.lightBody),
            child: original,
          );
    return content;
  }
}

class AppMaterial extends material.Material {
  const AppMaterial({
    super.key,
    super.type,
    super.elevation,
    super.color,
    super.shadowColor,
    super.surfaceTintColor,
    super.textStyle,
    super.borderRadius,
    super.shape,
    super.borderOnForeground,
    super.clipBehavior,
    super.animationDuration,
    super.child,
    super.animateColor,
  });
  @override
  Color? get color =>
      super.color == null ? null : AppAppearance.surface(super.color!);
  @override
  TextStyle? get textStyle => AppAppearance.textStyle(super.textStyle);
}

class AppAppBar extends material.AppBar {
  AppAppBar({
    super.key,
    super.leading,
    super.automaticallyImplyLeading,
    super.title,
    super.actions,
    super.automaticallyImplyActions,
    super.flexibleSpace,
    super.bottom,
    super.elevation,
    super.scrolledUnderElevation,
    super.notificationPredicate,
    super.shadowColor,
    super.surfaceTintColor,
    super.shape,
    super.backgroundColor,
    super.foregroundColor,
    super.iconTheme,
    super.actionsIconTheme,
    super.primary,
    super.centerTitle,
    super.excludeHeaderSemantics,
    super.titleSpacing,
    super.toolbarOpacity,
    super.bottomOpacity,
    super.toolbarHeight,
    super.leadingWidth,
    super.toolbarTextStyle,
    super.titleTextStyle,
    super.systemOverlayStyle,
    super.forceMaterialTransparency,
    super.useDefaultSemanticsOrder,
    super.clipBehavior,
    super.actionsPadding,
    super.animateColor,
  });
  @override
  Widget? get title {
    final source = super.title;
    if (source is material.Text && source.data != null) {
      return AppText(
        source.data!.toUpperCase(),
        style: source.style,
        maxLines: source.maxLines ?? 1,
        overflow: source.overflow ?? TextOverflow.ellipsis,
        textAlign: source.textAlign,
        textScaler: source.textScaler,
      );
    }
    return source;
  }

  @override
  Color? get backgroundColor => Colors.transparent;
  @override
  double? get elevation => 0;
  @override
  double? get scrolledUnderElevation => 0;
  @override
  Color? get surfaceTintColor => Colors.transparent;
  @override
  Color? get shadowColor => Colors.transparent;
  @override
  Color? get foregroundColor => AppColors.text;
  @override
  Widget? get flexibleSpace => super.flexibleSpace;
}

/// Visual feedback only: the enclosed button retains gestures and semantics.
class AppPressFeedback extends StatelessWidget {
  final Widget child;
  final bool enabled;
  const AppPressFeedback({super.key, required this.child, this.enabled = true});
  @override
  Widget build(BuildContext context) =>
      StudiphePressFeedback(enabled: enabled, child: child);
}

class AppPageTransition extends PageTransitionsBuilder {
  const AppPageTransition();
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    final curve = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    return ClipRect(
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(curve),
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (AppAppearance.dark)
              const ColoredBox(color: Colors.black)
            else
              const RepaintBoundary(
                child: CustomPaint(painter: _PastelMeshPainter()),
              ),
            child,
          ],
        ),
      ),
    );
  }
}

const appPageTransitions = PageTransitionsTheme(
  builders: {
    TargetPlatform.android: AppPageTransition(),
    TargetPlatform.iOS: AppPageTransition(),
    TargetPlatform.windows: AppPageTransition(),
    TargetPlatform.macOS: AppPageTransition(),
    TargetPlatform.linux: AppPageTransition(),
    TargetPlatform.fuchsia: AppPageTransition(),
  },
);

/// Entrance for in-page activities. A stable child is not rebuilt on each tick.
/// Unlike an outgoing switcher this never keeps two copies of a form alive.
class AppActivityTransition extends StatelessWidget {
  final Widget child;
  const AppActivityTransition({super.key, required this.child});
  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 5 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}

class AppGlassSearch extends StatelessWidget {
  final Widget child;
  const AppGlassSearch({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!AppAppearance.liquidGlass) return child;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: ColoredBox(
          color: AppAppearance.controlFill.withValues(alpha: .32),
          child: child,
        ),
      ),
    );
  }
}

class AppTextButton extends StatelessWidget {
  final Widget _button;
  final bool _enabled;
  AppTextButton({
    Key? key,
    required VoidCallback? onPressed,
    VoidCallback? onLongPress,
    ValueChanged<bool>? onHover,
    ValueChanged<bool>? onFocusChange,
    ButtonStyle? style,
    FocusNode? focusNode,
    bool autofocus = false,
    Clip? clipBehavior,
    WidgetStatesController? statesController,
    bool? isSemanticButton,
    required Widget child,
  }) : _enabled = onPressed != null || onLongPress != null,
       _button = material.TextButton(
         onPressed: onPressed,
         onLongPress: onLongPress,
         onHover: onHover,
         onFocusChange: onFocusChange,
         style: style,
         focusNode: focusNode,
         autofocus: autofocus,
         clipBehavior: clipBehavior ?? Clip.none,
         statesController: statesController,
         child: child,
       ),
       super(key: key);
  AppTextButton.icon({
    Key? key,
    required VoidCallback? onPressed,
    VoidCallback? onLongPress,
    ValueChanged<bool>? onHover,
    ValueChanged<bool>? onFocusChange,
    ButtonStyle? style,
    FocusNode? focusNode,
    bool autofocus = false,
    Clip? clipBehavior,
    WidgetStatesController? statesController,
    bool? isSemanticButton,
    Widget? icon,
    required Widget label,
    IconAlignment? iconAlignment,
  }) : _enabled = onPressed != null || onLongPress != null,
       _button = material.TextButton.icon(
         onPressed: onPressed,
         onLongPress: onLongPress,
         onHover: onHover,
         onFocusChange: onFocusChange,
         style: style,
         focusNode: focusNode,
         autofocus: autofocus,
         clipBehavior: clipBehavior ?? Clip.none,
         statesController: statesController,
         icon: icon,
         label: label,
         iconAlignment: iconAlignment,
       ),
       super(key: key);
  @override
  Widget build(BuildContext context) =>
      AppPressFeedback(enabled: _enabled, child: _button);
}

class AppOutlinedButton extends StatelessWidget {
  final Widget _button;
  final bool _enabled;
  AppOutlinedButton({
    Key? key,
    required VoidCallback? onPressed,
    VoidCallback? onLongPress,
    ValueChanged<bool>? onHover,
    ValueChanged<bool>? onFocusChange,
    ButtonStyle? style,
    FocusNode? focusNode,
    bool autofocus = false,
    Clip? clipBehavior,
    WidgetStatesController? statesController,
    bool? isSemanticButton,
    required Widget child,
  }) : _enabled = onPressed != null || onLongPress != null,
       _button = material.OutlinedButton(
         onPressed: onPressed,
         onLongPress: onLongPress,
         onHover: onHover,
         onFocusChange: onFocusChange,
         style: style,
         focusNode: focusNode,
         autofocus: autofocus,
         clipBehavior: clipBehavior ?? Clip.none,
         statesController: statesController,
         child: child,
       ),
       super(key: key);
  AppOutlinedButton.icon({
    Key? key,
    required VoidCallback? onPressed,
    VoidCallback? onLongPress,
    ValueChanged<bool>? onHover,
    ValueChanged<bool>? onFocusChange,
    ButtonStyle? style,
    FocusNode? focusNode,
    bool autofocus = false,
    Clip? clipBehavior,
    WidgetStatesController? statesController,
    bool? isSemanticButton,
    Widget? icon,
    required Widget label,
    IconAlignment? iconAlignment,
  }) : _enabled = onPressed != null || onLongPress != null,
       _button = material.OutlinedButton.icon(
         onPressed: onPressed,
         onLongPress: onLongPress,
         onHover: onHover,
         onFocusChange: onFocusChange,
         style: style,
         focusNode: focusNode,
         autofocus: autofocus,
         clipBehavior: clipBehavior ?? Clip.none,
         statesController: statesController,
         icon: icon,
         label: label,
         iconAlignment: iconAlignment,
       ),
       super(key: key);
  @override
  Widget build(BuildContext context) => AppPressFeedback(
    enabled: _enabled && !AppAppearance.liquidGlass,
    child: AppAppearance.liquidGlass
        ? _AppGlassMaterialButton(button: _button as ButtonStyleButton)
        : _button,
  );
}

class AppFilledButton extends StatelessWidget {
  final Widget _button;
  final bool _enabled;
  AppFilledButton({
    Key? key,
    required VoidCallback? onPressed,
    VoidCallback? onLongPress,
    ValueChanged<bool>? onHover,
    ValueChanged<bool>? onFocusChange,
    ButtonStyle? style,
    FocusNode? focusNode,
    bool autofocus = false,
    Clip? clipBehavior,
    WidgetStatesController? statesController,
    bool? isSemanticButton,
    required Widget child,
  }) : _enabled = onPressed != null || onLongPress != null,
       _button = material.FilledButton(
         onPressed: onPressed,
         onLongPress: onLongPress,
         onHover: onHover,
         onFocusChange: onFocusChange,
         style: style,
         focusNode: focusNode,
         autofocus: autofocus,
         clipBehavior: clipBehavior ?? Clip.none,
         statesController: statesController,
         child: child,
       ),
       super(key: key);
  AppFilledButton.icon({
    Key? key,
    required VoidCallback? onPressed,
    VoidCallback? onLongPress,
    ValueChanged<bool>? onHover,
    ValueChanged<bool>? onFocusChange,
    ButtonStyle? style,
    FocusNode? focusNode,
    bool autofocus = false,
    Clip? clipBehavior,
    WidgetStatesController? statesController,
    bool? isSemanticButton,
    Widget? icon,
    required Widget label,
    IconAlignment? iconAlignment,
  }) : _enabled = onPressed != null || onLongPress != null,
       _button = material.FilledButton.icon(
         onPressed: onPressed,
         onLongPress: onLongPress,
         onHover: onHover,
         onFocusChange: onFocusChange,
         style: style,
         focusNode: focusNode,
         autofocus: autofocus,
         clipBehavior: clipBehavior ?? Clip.none,
         statesController: statesController,
         icon: icon,
         label: label,
         iconAlignment: iconAlignment,
       ),
       super(key: key);
  @override
  Widget build(BuildContext context) => AppPressFeedback(
    enabled: _enabled && !AppAppearance.liquidGlass,
    child: AppAppearance.liquidGlass
        ? _AppGlassMaterialButton(button: _button as ButtonStyleButton)
        : _button,
  );
}

class AppElevatedButton extends StatelessWidget {
  final Widget _button;
  final bool _enabled;
  AppElevatedButton({
    Key? key,
    required VoidCallback? onPressed,
    VoidCallback? onLongPress,
    ValueChanged<bool>? onHover,
    ValueChanged<bool>? onFocusChange,
    ButtonStyle? style,
    FocusNode? focusNode,
    bool autofocus = false,
    Clip? clipBehavior,
    WidgetStatesController? statesController,
    bool? isSemanticButton,
    required Widget child,
  }) : _enabled = onPressed != null || onLongPress != null,
       _button = material.ElevatedButton(
         onPressed: onPressed,
         onLongPress: onLongPress,
         onHover: onHover,
         onFocusChange: onFocusChange,
         style: style,
         focusNode: focusNode,
         autofocus: autofocus,
         clipBehavior: clipBehavior ?? Clip.none,
         statesController: statesController,
         child: child,
       ),
       super(key: key);
  AppElevatedButton.icon({
    Key? key,
    required VoidCallback? onPressed,
    VoidCallback? onLongPress,
    ValueChanged<bool>? onHover,
    ValueChanged<bool>? onFocusChange,
    ButtonStyle? style,
    FocusNode? focusNode,
    bool autofocus = false,
    Clip? clipBehavior,
    WidgetStatesController? statesController,
    bool? isSemanticButton,
    Widget? icon,
    required Widget label,
    IconAlignment? iconAlignment,
  }) : _enabled = onPressed != null || onLongPress != null,
       _button = material.ElevatedButton.icon(
         onPressed: onPressed,
         onLongPress: onLongPress,
         onHover: onHover,
         onFocusChange: onFocusChange,
         style: style,
         focusNode: focusNode,
         autofocus: autofocus,
         clipBehavior: clipBehavior ?? Clip.none,
         statesController: statesController,
         icon: icon,
         label: label,
         iconAlignment: iconAlignment,
       ),
       super(key: key);
  @override
  Widget build(BuildContext context) => AppPressFeedback(
    enabled: _enabled && !AppAppearance.liquidGlass,
    child: AppAppearance.liquidGlass
        ? _AppGlassMaterialButton(button: _button as ButtonStyleButton)
        : _button,
  );
}

/// Adds the glass material while preserving the original button's colors,
/// labels, callbacks, keyboard focus, constraints and disabled state.
class _AppGlassMaterialButton extends StatefulWidget {
  final ButtonStyleButton button;
  const _AppGlassMaterialButton({required this.button});
  @override
  State<_AppGlassMaterialButton> createState() =>
      _AppGlassMaterialButtonState();
}

class _AppGlassMaterialButtonState extends State<_AppGlassMaterialButton> {
  final _ownStates = WidgetStatesController();
  @override
  void dispose() {
    _ownStates.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final source = widget.button;
    final theme = Theme.of(context);
    final inherited = source is material.FilledButton
        ? theme.filledButtonTheme.style
        : source is material.ElevatedButton
        ? theme.elevatedButtonTheme.style
        : source is material.TextButton
        ? theme.textButtonTheme.style
        : theme.outlinedButtonTheme.style;
    final style = (inherited ?? const ButtonStyle()).merge(source.style);
    final primaryAction =
        source is material.FilledButton ||
        source is material.ElevatedButton;
    final states = source.statesController ?? _ownStates;
    return AnimatedBuilder(
      animation: states,
      builder: (context, _) {
        final current = {
          ...states.value,
          if (source.onPressed == null && source.onLongPress == null)
            WidgetState.disabled,
        };
        final color =
            style.backgroundColor?.resolve(current) ??
            (source is material.FilledButton
                ? theme.colorScheme.primary
                : Colors.transparent);
        final transparent = style.copyWith(
          foregroundColor: color.a > .45 && !AppAppearance.neutral(color)
              ? const WidgetStatePropertyAll(Colors.white)
              : style.foregroundColor,
          side: const WidgetStatePropertyAll(BorderSide.none),
          backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(0),
          shadowColor: const WidgetStatePropertyAll(Colors.transparent),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
          // The outer glass owns the highlight. A Material hover/press overlay
          // otherwise draws a second, inset pill inside the tinted glass.
          overlayColor: primaryAction
              ? const WidgetStatePropertyAll(Colors.transparent)
              : style.overlayColor,
          splashFactory: primaryAction
              ? NoSplash.splashFactory
              : style.splashFactory,
          tapTargetSize: primaryAction
              ? MaterialTapTargetSize.shrinkWrap
              : style.tapTargetSize,
        );
        late final Widget control;
        if (source is material.FilledButton) {
          control = material.FilledButton(
            onPressed: source.onPressed,
            onLongPress: source.onLongPress,
            onHover: source.onHover,
            onFocusChange: source.onFocusChange,
            focusNode: source.focusNode,
            autofocus: source.autofocus,
            clipBehavior: source.clipBehavior ?? Clip.none,
            statesController: states,
            style: transparent,
            child: source.child!,
          );
        } else if (source is material.ElevatedButton) {
          control = material.ElevatedButton(
            onPressed: source.onPressed,
            onLongPress: source.onLongPress,
            onHover: source.onHover,
            onFocusChange: source.onFocusChange,
            focusNode: source.focusNode,
            autofocus: source.autofocus,
            clipBehavior: source.clipBehavior ?? Clip.none,
            statesController: states,
            style: transparent,
            child: source.child!,
          );
        } else if (source is material.TextButton) {
          control = material.TextButton(
            onPressed: source.onPressed,
            onLongPress: source.onLongPress,
            onHover: source.onHover,
            onFocusChange: source.onFocusChange,
            focusNode: source.focusNode,
            autofocus: source.autofocus,
            clipBehavior: source.clipBehavior ?? Clip.none,
            statesController: states,
            style: transparent,
            child: source.child!,
          );
        } else {
          control = material.OutlinedButton(
            onPressed: source.onPressed,
            onLongPress: source.onLongPress,
            onHover: source.onHover,
            onFocusChange: source.onFocusChange,
            focusNode: source.focusNode,
            autofocus: source.autofocus,
            clipBehavior: source.clipBehavior ?? Clip.none,
            statesController: states,
            style: transparent,
            child: source.child!,
          );
        }
        if (primaryAction) {
          return StudipheGlassButton(
            // Preserve the Material child's keyboard, focus, long-press and
            // callback handling; use the exact capture-button glass surface.
            onTap: () {},
            enabled: source.onPressed != null || source.onLongPress != null,
            canRequestFocus: false,
            excludeFromSemantics: true,
            color: color.a == 1 && !AppAppearance.neutral(color)
                ? color.withValues(alpha: .9)
                : color,
            child: _AppButtonInk(
              preserve: color.a > .45 && !AppAppearance.neutral(color),
              child: control,
            ),
          );
        }
        return glass.GlassButton.custom(
          // The Material child owns actions, long press, focus and semantics.
          // The library observes the pointer for the optical/elastic surface.
          onTap: () {},
          enabled: source.onPressed != null || source.onLongPress != null,
          width: null,
          height: null,
          canRequestFocus: false,
          excludeFromSemantics: true,
          settings: studipheGlassSettings(),
          quality: StudipheGlassTuning.buttonQuality,
          useOwnLayer: true,
          shape: StudipheGlassTuning.buttonShape,
          tintColor: color.a == 1 && !AppAppearance.neutral(color)
              ? color.withValues(alpha: .88)
              : color,
          anchorStretch: true,
          stretch: StudipheGlassTuning.get('stretch'),
          resistance: .015,
          anchorStretchSettings: const glass.AnchorStretchSettings(
            intensity: .30,
            squashFactor: .10,
            translationDamping: .08,
            bounciness: .06,
          ),
          child: _AppButtonInk(
            preserve: color.a > .45 && !AppAppearance.neutral(color),
            child: control,
          ),
        );
      },
    );
  }
}

/// Review choices retain animated geometry and use the shared glass surface.
class AppReviewAnimatedSurface extends StatelessWidget {
  final bool glassSurface;
  final AnimatedContainer _layout;
  AppReviewAnimatedSurface({
    super.key,
    this.glassSurface = false,
    required Duration duration,
    Curve curve = Curves.linear,
    VoidCallback? onEnd,
    AlignmentGeometry? alignment,
    EdgeInsetsGeometry? padding,
    Color? color,
    Decoration? decoration,
    Decoration? foregroundDecoration,
    double? width,
    double? height,
    BoxConstraints? constraints,
    EdgeInsetsGeometry? margin,
    Matrix4? transform,
    AlignmentGeometry? transformAlignment,
    Clip clipBehavior = Clip.none,
    Widget? child,
  }) : _layout = AnimatedContainer(
         duration: duration,
         curve: curve,
         onEnd: onEnd,
         alignment: alignment,
         padding: padding,
         color: color,
         decoration: decoration,
         foregroundDecoration: foregroundDecoration,
         width: width,
         height: height,
         constraints: constraints,
         margin: margin,
         transform: transform,
         transformAlignment: transformAlignment,
         clipBehavior: clipBehavior,
         child: child,
       );
  @override
  Widget build(BuildContext context) {
    final box = _layout.decoration is BoxDecoration
        ? _layout.decoration as BoxDecoration
        : null;
    final surface =
        box != null &&
            AppAppearance.liquidGlass &&
            (box.color == null || box.color!.a == 0)
        ? box.copyWith(color: AppAppearance.controlFill)
        : _layout.decoration;
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : _layout.duration,
      curve: _layout.curve,
      onEnd: _layout.onEnd,
      constraints: _layout.constraints,
      margin: _layout.margin,
      transform: _layout.transform,
      transformAlignment: _layout.transformAlignment,
      child: AppSurface(
        glassSurface: glassSurface,
        alignment: _layout.alignment,
        padding: _layout.padding,
        decoration: surface,
        foregroundDecoration: _layout.foregroundDecoration,
        clipBehavior: _layout.clipBehavior,
        child: _layout.child,
      ),
    );
  }
}
