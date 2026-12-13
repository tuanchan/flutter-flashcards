import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/material.dart' as material;
import 'package:flutter/foundation.dart';
import 'package:liquid_glass_tab_bar/liquid_glass_tab_bar.dart' as tabs;
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as glass;

/// Inline text tabs share one appearance and preserve the desktop renderer.
class StudipheTabBar extends StatelessWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool enabled;
  const StudipheTabBar({
    super.key,
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
    this.enabled = true,
  }) : assert(labels.length >= 2);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final supportsGlass =
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android);
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    final index = selectedIndex.clamp(0, labels.length - 1);
    final bar = supportsGlass && !reducedMotion
        ? MediaQuery.removePadding(
            context: context,
            removeBottom: true,
            child: tabs.LiquidGlassTabBar(
              currentIndex: index,
              onTap: onSelected,
              selectedColor: theme.colorScheme.primary,
              unselectedColor: theme.colorScheme.onSurfaceVariant,
              style: const tabs.LiquidGlassTabBarStyle(
                capsuleHeight: 40,
                capsuleInset: 4,
                capsuleOverhang: 2,
                horizontalMargin: 0,
                bottomGap: 0,
              ),
              items: [
                for (final label in labels)
                  tabs.LiquidGlassTabItem.builder(
                    semanticLabel: label,
                    iconBuilder: (color) => Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: color,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          )
        : _DesktopTabBar(labels: labels, index: index, onSelected: onSelected);
    return StudiphePressFeedback(
      enabled:
          false, // Track pointers for refresh, without scaling the tab bar.
      child: IgnorePointer(
        ignoring: !enabled,
        child: Opacity(opacity: enabled ? 1 : .55, child: bar),
      ),
    );
  }
}

class _DesktopTabBar extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onSelected;
  const _DesktopTabBar({
    required this.labels,
    required this.index,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          height: 48,
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(
              alpha: dark ? .65 : .55,
            ),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: theme.colorScheme.onSurface.withValues(alpha: .12),
            ),
          ),
          padding: const EdgeInsets.all(4),
          child: tabs.DropletTrack(
            slotCount: labels.length,
            selectedSlot: index,
            onSlotSelected: onSelected,
            capsuleHeight: 40,
            indicatorBuilder: (context, glass) => const SizedBox.shrink(),
            indicatorBelowBuilder: (context, glass) => DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: dark ? .18 : .85),
                borderRadius: BorderRadius.circular(99),
                border: Border.all(color: Colors.white.withValues(alpha: .35)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: .08),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
            ),
            itemBuilder: (context, i, active) => Semantics(
              button: true,
              selected: i == index,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(
                    labels[i],
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: active
                          ? theme.colorScheme.primary
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Plain text/icon controls retain lightweight Material feedback. Optical
/// surfaces and drag physics below come from liquid_glass_widgets 1.25.0.
class StudiphePressFeedback extends StatefulWidget {
  static final controlPointers = <int>{};
  final Widget child;
  final bool enabled;
  const StudiphePressFeedback({
    super.key,
    required this.child,
    this.enabled = true,
  });
  @override
  State<StudiphePressFeedback> createState() => _StudiphePressFeedbackState();
}

class _StudiphePressFeedbackState extends State<StudiphePressFeedback> {
  int? pointer;
  @override
  Widget build(BuildContext context) => Listener(
    onPointerDown: (event) {
      StudiphePressFeedback.controlPointers.add(event.pointer);
      if (widget.enabled && pointer == null && event.buttons & 1 != 0)
        setState(() => pointer = event.pointer);
    },
    onPointerUp: (event) {
      StudiphePressFeedback.controlPointers.remove(event.pointer);
      if (pointer == event.pointer) setState(() => pointer = null);
    },
    onPointerCancel: (event) {
      StudiphePressFeedback.controlPointers.remove(event.pointer);
      if (pointer == event.pointer) setState(() => pointer = null);
    },
    child: AnimatedScale(
      scale:
          pointer != null &&
              widget.enabled &&
              !MediaQuery.disableAnimationsOf(context)
          ? .985
          : 1,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 130),
      curve: Curves.easeOutCubic,
      child: widget.child,
    ),
  );
}

class StudipheGlassTuning {
  static const defaults = <String, double>{
    'thickness': 14,
    'blur': 8,
    'refractiveIndex': 1.16,
    'ambientRim': 0,
    'rimWidth': 0,
    'lightIntensity': .28,
    'glowIntensity': .18,
    'saturation': 1,
    'stretch': .35,
    'radius': 24,
    'premium': 0,
  };
  static final values = Map<String, double>.of(defaults);
  static double get(String key) {
    final fallback = defaults[key];
    if (fallback == null) {
      throw ArgumentError.value(key, 'key', 'Unknown glass setting');
    }
    // Hot reload retains the mutable map, which may predate newly added keys.
    final value = values[key];
    return value != null && value.isFinite ? value : fallback;
  }

  static glass.GlassQuality get buttonQuality => get('premium') == 1
      ? glass.GlassQuality.premium
      : glass.GlassQuality.standard;
  static glass.LiquidShape get buttonShape => get('premium') == 1
      ? glass.LiquidRoundedRectangle(borderRadius: get('radius'))
      : glass.LiquidRoundedSuperellipse(borderRadius: get('radius'));
}

glass.LiquidGlassSettings studipheGlassSettings([Color? tint]) =>
    glass.LiquidGlassSettings(
      glassColor: tint ?? Colors.transparent,
      bodyMode: glass.GlassBodyMode.clear,
      thickness: StudipheGlassTuning.get('thickness'),
      blur: StudipheGlassTuning.get('blur'),
      refractiveIndex: StudipheGlassTuning.get('refractiveIndex'),
      chromaticAberration: .002,
      lightIntensity: StudipheGlassTuning.get('lightIntensity'),
      // Premium's ambientRim controls the physical rim-band width in logical
      // pixels; Fresnel strength controls brightness independently of width.
      ambientRim: StudipheGlassTuning.get('rimWidth'),
      fresnelStrength: 1 + StudipheGlassTuning.get('ambientRim'),
      glowIntensity: StudipheGlassTuning.get('glowIntensity'),
      saturation: StudipheGlassTuning.get('saturation'),
      shadowElevation: .5,
    );

/// A single library-rendered material. No painted border, lens strips,
/// inner outline or extra tinted panel is placed over the shader.
class StudipheGlassSurface extends StatelessWidget {
  final Widget? child;
  final double? width, height;
  final EdgeInsetsGeometry? padding, margin;
  final AlignmentGeometry? alignment;
  final glass.LiquidShape? shape;
  final glass.GlassQuality? quality;
  final Color? color;
  final double radius;
  const StudipheGlassSurface({
    super.key,
    this.child,
    this.width,
    this.height,
    this.padding,
    this.margin,
    this.alignment,
    this.shape,
    this.quality,
    this.color,
    this.radius = 16,
  });
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final tint =
        color ??
        (dark ? const Color(0xff171717) : Colors.white).withValues(
          alpha: dark ? .32 : .48,
        );
    return Container(
      width: width,
      height: height,
      margin: margin,
      child: glass.AdaptiveGlass(
        shape: shape ?? glass.LiquidRoundedSuperellipse(borderRadius: radius),
        settings: studipheGlassSettings(tint),
        quality: quality ?? glass.GlassQuality.standard,
        useOwnLayer: true,
        allowElevation: false,
        child: Padding(
          padding: padding ?? EdgeInsets.zero,
          child: alignment == null
              ? child ?? const SizedBox.shrink()
              : Align(alignment: alignment!, child: child),
        ),
      ),
    );
  }
}

class StudipheGlassButton extends StatefulWidget {
  final VoidCallback onTap;
  final bool enabled;
  final Widget child;
  final double? width, height;
  final Color? color;
  final glass.LiquidShape? shape;
  final glass.GlassQuality? quality;
  final bool canRequestFocus;
  final bool excludeFromSemantics;
  const StudipheGlassButton({
    super.key,
    required this.onTap,
    required this.child,
    this.enabled = true,
    this.width,
    this.height,
    this.color,
    this.shape,
    this.quality,
    this.canRequestFocus = true,
    this.excludeFromSemantics = false,
  });
  @override
  State<StudipheGlassButton> createState() => _StudipheGlassButtonState();
}

class StudipheIconButton extends material.IconButton {
  final bool liquidGlass;
  const StudipheIconButton({
    super.key,
    required super.icon,
    required super.onPressed,
    this.liquidGlass = true,
    super.iconSize,
    super.visualDensity,
    super.padding,
    super.alignment,
    super.splashRadius,
    super.color,
    super.focusColor,
    super.hoverColor,
    super.highlightColor,
    super.splashColor,
    super.disabledColor,
    super.mouseCursor,
    super.focusNode,
    super.autofocus,
    super.tooltip,
    super.enableFeedback,
    super.constraints,
    super.style,
    super.isSelected,
    super.selectedIcon,
  });
  bool get _hasFill =>
      (super.style?.backgroundColor?.resolve({})?.a ?? 0) > .05;
  @override
  ButtonStyle? get style => !liquidGlass || !_hasFill
      ? super.style
      : (super.style ?? const ButtonStyle()).copyWith(
          backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
          shadowColor: const WidgetStatePropertyAll(Colors.transparent),
          elevation: const WidgetStatePropertyAll(0),
        );
  @override
  Widget build(BuildContext context) {
    final button = super.build(context);
    if (!liquidGlass || !_hasFill) {
      return StudiphePressFeedback(enabled: onPressed != null, child: button);
    }
    return StudiphePressFeedback(
      enabled: false,
      child: glass.GlassButton.custom(
        onTap: () {},
        enabled: onPressed != null,
        width: null,
        height: null,
        canRequestFocus: false,
        excludeFromSemantics: true,
        shape: StudipheGlassTuning.buttonShape,
        tintColor: super.style?.backgroundColor?.resolve({
          if (onPressed == null) WidgetState.disabled,
        }),
        settings: studipheGlassSettings(),
        useOwnLayer: true,
        quality: StudipheGlassTuning.buttonQuality,
        stretch: StudipheGlassTuning.get('stretch'),
        anchorStretch: true,
        anchorStretchSettings: const glass.AnchorStretchSettings(
          intensity: .3,
          squashFactor: .1,
          translationDamping: .08,
          bounciness: .06,
        ),
        child: button,
      ),
    );
  }
}

class _StudipheGlassButtonState extends State<StudipheGlassButton> {
  @override
  Widget build(BuildContext context) => StudiphePressFeedback(
    enabled: false,
    child: glass.GlassButton.custom(
      onTap: widget.onTap,
      enabled: widget.enabled,
      width: widget.width,
      height: widget.height,
      shape: widget.shape ?? StudipheGlassTuning.buttonShape,
      settings: studipheGlassSettings(),
      quality: widget.quality ?? StudipheGlassTuning.buttonQuality,
      useOwnLayer: true,
      tintColor: widget.color,
      canRequestFocus: widget.canRequestFocus,
      excludeFromSemantics: widget.excludeFromSemantics,
      // Source: GlassButton + LiquidStretch, anchored deformation rather than
      // moving the whole control. The library handles release springs/motion.
      stretch: StudipheGlassTuning.get('stretch'),
      resistance: .012,
      anchorStretch: true,
      anchorStretchSettings: const glass.AnchorStretchSettings(
        intensity: .45,
        squashFactor: .12,
        translationDamping: .10,
        bounciness: .08,
      ),
      persistPressOnDrag: true,
      child: widget.child,
    ),
  );
}

class _DropdownChoice<T> {
  final T? value;
  const _DropdownChoice(this.value);
}

class StudipheMenuDividerItem<T> extends DropdownMenuItem<T> {
  const StudipheMenuDividerItem({super.key})
    : super(enabled: false, child: const Divider(height: 12));
}

/// A single glass panel for the entire menu, rather than one blur per row.
class StudipheDropdownButton<T> extends StatefulWidget {
  final T? value;
  final List<DropdownMenuItem<T>>? items;
  final ValueChanged<T?>? onChanged;
  final Widget? hint, icon;
  final bool isExpanded, isDense, liquidGlass;
  final Color? dropdownColor, iconEnabledColor;
  final TextStyle? style;
  final BorderRadius? borderRadius;
  final double? menuMaxHeight;
  final Widget? trigger;
  final bool glassTrigger;
  final VoidCallback? onOpened, onCanceled;
  const StudipheDropdownButton({
    super.key,
    this.value,
    this.items,
    this.onChanged,
    this.hint,
    this.icon,
    this.isExpanded = false,
    this.isDense = true,
    this.liquidGlass = true,
    this.dropdownColor,
    this.iconEnabledColor,
    this.style,
    this.borderRadius,
    this.menuMaxHeight,
    this.trigger,
    this.glassTrigger = false,
    this.onOpened,
    this.onCanceled,
  });
  @override
  State<StudipheDropdownButton<T>> createState() =>
      _StudipheDropdownButtonState<T>();
}

class _StudipheDropdownButtonState<T> extends State<StudipheDropdownButton<T>> {
  bool open = false;
  Future<void> _open() async {
    final items = widget.items ?? [];
    if (open || widget.onChanged == null || items.isEmpty) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    final box = context.findRenderObject() as RenderBox;
    final overlay = navigator.overlay!.context.findRenderObject() as RenderBox;
    final anchor = box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final foreground = dark ? const Color(0xfff8fbff) : const Color(0xff183153);
    final captured = InheritedTheme.capture(
      from: context,
      to: navigator.context,
    );
    setState(() => open = true);
    try {
      widget.onOpened?.call();
      final result = await showGeneralDialog<_DropdownChoice<T>>(
        context: context,
        useRootNavigator: true,
        barrierDismissible: true,
        barrierColor: Colors.transparent,
        barrierLabel: MaterialLocalizations.of(
          context,
        ).modalBarrierDismissLabel,
        transitionDuration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 180),
        transitionBuilder: (context, animation, secondary, child) =>
            FadeTransition(
              opacity: animation,
              child: ScaleTransition(
                scale: Tween(begin: .97, end: 1.0).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  ),
                ),
                child: child,
              ),
            ),
        pageBuilder: (routeContext, _, _) => captured.wrap(
          LayoutBuilder(
            builder: (context, bounds) {
              final safe = MediaQuery.paddingOf(context);
              final topEdge = safe.top + 8;
              final bottomEdge =
                  bounds.maxHeight -
                  safe.bottom -
                  MediaQuery.viewInsetsOf(context).bottom -
                  8;
              final below = math.max(0.0, bottomEdge - anchor.bottom - 6);
              final above = math.max(0.0, anchor.top - topEdge - 6);
              final down =
                  below >= math.min(240, items.length * 48.0) || below >= above;
              final available = down ? below : above;
              final height = math.min(
                widget.menuMaxHeight ?? 360.0,
                math.min(items.length * 52.0 + 12, available),
              );
              final width = math.min(
                math.max(anchor.width, 180.0),
                bounds.maxWidth - 24,
              );
              final left = anchor.left.clamp(
                12.0,
                math.max(12.0, bounds.maxWidth - width - 12),
              );
              final top = (down ? anchor.bottom + 6 : anchor.top - height - 6)
                  .clamp(topEdge, math.max(topEdge, bottomEdge - height));
              return Stack(
                children: [
                  Positioned(
                    left: left.toDouble(),
                    top: top.toDouble(),
                    width: width,
                    child: Material(
                      type: MaterialType.transparency,
                      child: StudipheGlassSurface(
                        radius: 18,
                        color: (dark ? Colors.black : const Color(0xfff5f7ff))
                            .withValues(alpha: dark ? .38 : .50),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(maxHeight: height),
                          child: ListView.builder(
                            shrinkWrap: true,
                            padding: const EdgeInsets.all(6),
                            itemCount: items.length,
                            itemBuilder: (context, index) {
                              final item = items[index];
                              if (item is StudipheMenuDividerItem<T>) {
                                return item.child;
                              }
                              final selected = item.value == widget.value;
                              return Semantics(
                                selected: selected,
                                child: Material(
                                  type: MaterialType.transparency,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    hoverColor: theme.colorScheme.primary
                                        .withValues(alpha: .05),
                                    highlightColor: theme.colorScheme.primary
                                        .withValues(alpha: .04),
                                    splashColor: theme.colorScheme.primary
                                        .withValues(alpha: .07),
                                    onTap: !item.enabled
                                        ? null
                                        : () {
                                            navigator.pop(
                                              _DropdownChoice(item.value),
                                            );
                                            item.onTap?.call();
                                          },
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        minHeight: 48,
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                          vertical: 10,
                                        ),
                                        child: DefaultTextStyle.merge(
                                          style: TextStyle(
                                            color: item.enabled
                                                ? foreground
                                                : foreground.withValues(
                                                    alpha: .4,
                                                  ),
                                            fontSize: 14,
                                          ),
                                          child: IconTheme(
                                            data: IconThemeData(
                                              color: foreground,
                                              size: 18,
                                            ),
                                            child: Row(
                                              children: [
                                                Expanded(child: item.child),
                                                if (selected) ...[
                                                  const SizedBox(width: 10),
                                                  Icon(
                                                    Icons.check_rounded,
                                                    size: 18,
                                                    color: theme
                                                        .colorScheme
                                                        .primary,
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            },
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
      );
      if (mounted && result != null) widget.onChanged?.call(result.value);
      if (mounted && result == null) widget.onCanceled?.call();
    } finally {
      if (mounted) setState(() => open = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.liquidGlass) {
      return DropdownButton<T>(
        // The surrounding field already supplies its outline.
        underline: const SizedBox.shrink(),
        value: widget.value,
        items: widget.items,
        onChanged: widget.onChanged,
        hint: widget.hint,
        icon: widget.icon,
        isExpanded: widget.isExpanded,
        isDense: widget.isDense,
        dropdownColor: widget.dropdownColor,
        style: widget.style,
        borderRadius: widget.borderRadius,
        menuMaxHeight: widget.menuMaxHeight,
        iconEnabledColor: widget.iconEnabledColor,
      );
    }
    final matches = (widget.items ?? []).where(
      (item) => item.value == widget.value,
    );
    final selected =
        widget.trigger ?? (matches.isEmpty ? widget.hint : matches.first.child);
    final foreground = Theme.of(context).colorScheme.onSurface;
    if (widget.trigger != null && widget.glassTrigger) {
      return glass.GlassButton.custom(
        onTap: _open,
        enabled: widget.onChanged != null,
        width: null,
        height: null,
        shape: const glass.LiquidRoundedSuperellipse(borderRadius: 12),
        settings: studipheGlassSettings(),
        useOwnLayer: true,
        quality: glass.GlassQuality.standard,
        tintColor: Theme.of(context).colorScheme.surface.withValues(alpha: .28),
        anchorStretch: true,
        stretch: StudipheGlassTuning.get('stretch'),
        anchorStretchSettings: const glass.AnchorStretchSettings(
          intensity: .35,
          squashFactor: .1,
          translationDamping: .08,
          bounciness: .06,
        ),
        child: widget.trigger!,
      );
    }
    if (widget.trigger != null) {
      return Semantics(
        button: true,
        expanded: open,
        enabled: widget.onChanged != null,
        child: StudiphePressFeedback(
          enabled: widget.onChanged != null,
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: widget.onChanged == null ? null : _open,
              borderRadius: BorderRadius.circular(12),
              child: widget.trigger,
            ),
          ),
        ),
      );
    }
    return Semantics(
      button: true,
      expanded: open,
      enabled: widget.onChanged != null,
      child: StudipheGlassSurface(
        radius: 12,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onChanged == null ? null : _open,
            borderRadius: BorderRadius.circular(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 44),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: DefaultTextStyle.merge(
                  style: (widget.style ?? const TextStyle()).copyWith(
                    color: foreground,
                  ),
                  child: Row(
                    mainAxisSize: widget.isExpanded
                        ? MainAxisSize.max
                        : MainAxisSize.min,
                    children: [
                      if (widget.isExpanded)
                        Expanded(child: selected ?? const SizedBox.shrink())
                      else
                        Flexible(child: selected ?? const SizedBox.shrink()),
                      if (widget.trigger == null) ...[
                        const SizedBox(width: 10),
                        AnimatedRotation(
                          turns: open ? .5 : 0,
                          duration: const Duration(milliseconds: 180),
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 20,
                            color: foreground,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class StudipheDropdownButtonFormField<T> extends FormField<T> {
  StudipheDropdownButtonFormField({
    super.key,
    T? value,
    T? initialValue,
    required List<DropdownMenuItem<T>>? items,
    ValueChanged<T?>? onChanged,
    InputDecoration decoration = const InputDecoration(),
    TextStyle? style,
    Widget? icon,
    Widget? hint,
    bool isExpanded = false,
    Color? dropdownColor,
    Color? iconEnabledColor,
    double? menuMaxHeight,
    BorderRadius? borderRadius,
    bool liquidGlass = true,
    super.validator,
    super.onSaved,
    super.autovalidateMode,
  }) : super(
         initialValue: initialValue ?? value,
         enabled: onChanged != null,
         builder: (field) => InputDecorator(
           decoration: liquidGlass
               ? decoration.copyWith(
                   filled: false,
                   fillColor: Colors.transparent,
                   border: InputBorder.none,
                   enabledBorder: InputBorder.none,
                   focusedBorder: InputBorder.none,
                   disabledBorder: InputBorder.none,
                   errorText: field.errorText,
                   contentPadding: const EdgeInsets.symmetric(vertical: 4),
                   labelStyle: TextStyle(
                     color: Theme.of(
                       field.context,
                     ).colorScheme.onSurfaceVariant,
                   ),
                   floatingLabelStyle: TextStyle(
                     color: Theme.of(field.context).colorScheme.primary,
                   ),
                   hintStyle: TextStyle(
                     color: Theme.of(
                       field.context,
                     ).colorScheme.onSurfaceVariant,
                   ),
                 )
               : decoration.copyWith(errorText: field.errorText),
           isEmpty: field.value == null,
           child: StudipheDropdownButton<T>(
             value: field.value,
             items: items,
             onChanged: onChanged == null
                 ? null
                 : (value) {
                     field.didChange(value);
                     onChanged(value);
                   },
             icon: icon,
             hint: hint,
             isExpanded: isExpanded,
             style: style,
             dropdownColor: dropdownColor,
             iconEnabledColor: iconEnabledColor,
             menuMaxHeight: menuMaxHeight,
             borderRadius: borderRadius,
             liquidGlass: liquidGlass,
           ),
         ),
       );
  @override
  FormFieldState<T> createState() => _StudipheDropdownFormState<T>();
}

class _StudipheDropdownFormState<T> extends FormFieldState<T> {
  @override
  void didUpdateWidget(covariant StudipheDropdownButtonFormField<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialValue != widget.initialValue) {
      setValue(widget.initialValue);
    }
  }
}
