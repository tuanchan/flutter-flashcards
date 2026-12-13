part of flutterflashcard_main;

/// One palette and control style for every dialog, including legacy black pages.
class AppUi extends InheritedWidget {
  static const primary = Color(0xff3e5cff);
  final AiUiColors colors;
  const AppUi({super.key, required this.colors, required super.child});
  static AiUiColors of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppUi>()?.colors ??
      AiUiColors.of(context);
  @override
  bool updateShouldNotify(AppUi oldWidget) =>
      colors.dark != oldWidget.colors.dark;
  static ThemeData theme(BuildContext context, AiUiColors colors) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
    );
    final button = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(64, 44)),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled) ? colors.muted : colors.text,
      ),
      backgroundColor: WidgetStatePropertyAll(colors.panel2),
      side: WidgetStatePropertyAll(BorderSide(color: colors.border)),
      shape: WidgetStatePropertyAll(shape),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
      ),
      animationDuration: const Duration(milliseconds: 140),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.pressed)
            ? primary.withValues(alpha: .16)
            : null,
      ),
    );
    return Theme.of(context).copyWith(
      brightness: colors.dark ? Brightness.dark : Brightness.light,
      colorScheme: colors.scheme,
      textTheme: Theme.of(
        context,
      ).textTheme.apply(bodyColor: colors.text, displayColor: colors.text),
      primaryTextTheme: Theme.of(context).primaryTextTheme.apply(
        bodyColor: colors.text,
        displayColor: colors.text,
      ),
      iconTheme: Theme.of(context).iconTheme.copyWith(color: colors.text),
      primaryIconTheme: Theme.of(
        context,
      ).primaryIconTheme.copyWith(color: colors.text),
      scaffoldBackgroundColor: colors.panel,
      dividerColor: colors.border,
      dialogTheme: DialogThemeData(
        backgroundColor: colors.panel,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: colors.border.withValues(alpha: .65)),
        ),
        titleTextStyle: TextStyle(
          color: colors.text,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: TextStyle(
          color: colors.muted,
          fontSize: 14,
          height: 1.5,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: button.copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.disabled) ? colors.border : primary,
          ),
          foregroundColor: const WidgetStatePropertyAll(Colors.white),
          side: const WidgetStatePropertyAll(BorderSide.none),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: button.copyWith(
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.disabled) ? colors.border : primary,
          ),
          foregroundColor: const WidgetStatePropertyAll(Colors.white),
          side: const WidgetStatePropertyAll(BorderSide.none),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: button.copyWith(
          foregroundColor: WidgetStateProperty.resolveWith(
            (states) =>
                states.contains(WidgetState.disabled) ? colors.muted : primary,
          ),
          side: WidgetStateProperty.resolveWith(
            (states) => BorderSide(
              color: states.contains(WidgetState.disabled)
                  ? colors.border
                  : primary,
            ),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: button.copyWith(
          backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
          side: const WidgetStatePropertyAll(BorderSide.none),
          elevation: const WidgetStatePropertyAll(0),
          shadowColor: const WidgetStatePropertyAll(Colors.transparent),
          surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: const WidgetStatePropertyAll(Colors.white),
        trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? primary : colors.border,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        visualDensity: VisualDensity.compact,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        checkColor: const WidgetStatePropertyAll(Colors.white),
        fillColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? primary : colors.panel2,
        ),
        side: BorderSide(color: colors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: AppAppearance.menuFill,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: TextStyle(color: colors.text),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppAppearance.controlFill,
        labelStyle: TextStyle(color: colors.muted),
        hintStyle: TextStyle(color: colors.muted),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: BorderSide(color: colors.blue),
        ),
      ),
    );
  }
}

/// Readable result sheet, shared by study completion and review results.
class AppResultPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  const AppResultPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });
  @override
  Widget build(BuildContext context) {
    final colors = AiUiColors.of(context);
    if (AppAppearance.liquidGlass) {
      return StudipheGlassSurface(
        quality: glass.GlassQuality.standard,
        shape: const glass.LiquidRoundedSuperellipse(borderRadius: 22),
        color: colors.panel.withValues(alpha: .60),
        padding: padding,
        child: child,
      );
    }
    Widget panel = material.Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: colors.panel.withValues(
          alpha: AppAppearance.liquidGlass ? .96 : 1,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.border.withValues(alpha: .7)),
      ),
      child: child,
    );
    if (AppAppearance.liquidGlass) {
      panel = ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: panel,
        ),
      );
    }
    return panel;
  }
}

Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
  String? barrierLabel,
  bool useSafeArea = true,
  bool useRootNavigator = true,
  RouteSettings? routeSettings,
  Offset? anchorPoint,
  bool? requestFocus,
}) {
  final colors = AppUi.of(context);
  return material.showDialog<T>(
    context: context,
    animationStyle: MediaQuery.disableAnimationsOf(context)
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: Duration(milliseconds: 220),
            reverseDuration: Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
    barrierDismissible: barrierDismissible,
    barrierColor: barrierColor ?? Colors.black.withValues(alpha: .65),
    barrierLabel: barrierLabel,
    useSafeArea: useSafeArea,
    useRootNavigator: useRootNavigator,
    routeSettings: routeSettings,
    anchorPoint: anchorPoint,
    requestFocus: requestFocus,
    builder: (dialogContext) => Theme(
      data: AppUi.theme(dialogContext, colors),
      child: AppUi(
        colors: colors,
        child: _AppDialogPanelScope(
          enabled: true,
          child: Builder(builder: builder),
        ),
      ),
    ),
  );
}

class AppQuestionCountPicker extends StatelessWidget {
  final FixedExtentScrollController controller;
  final int value, min, max;
  final ValueChanged<int> onChanged;
  const AppQuestionCountPicker({
    super.key,
    required this.controller,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) {
    final colors = AppUi.of(context);
    final count = max - min + 1;
    if (count <= 0) return const SizedBox.shrink();
    return SizedBox(
      height: 114,
      child: Stack(
        alignment: Alignment.center,
        children: [
          ListWheelScrollView.useDelegate(
            controller: controller,
            itemExtent: 38,
            diameterRatio: 2.5,
            perspective: .002,
            physics: const FixedExtentScrollPhysics(),
            onSelectedItemChanged: (index) => onChanged(min + index % count),
            childDelegate: ListWheelChildLoopingListDelegate(
              children: [
                for (var number = min; number <= max; number++)
                  Center(
                    child: Text(
                      '$number',
                      style: TextStyle(
                        color: number == value ? colors.text : colors.muted,
                        fontSize: number == value ? 20 : 15,
                        fontWeight: number == value
                            ? FontWeight.w800
                            : FontWeight.w400,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class AppSwitch extends StatelessWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  const AppSwitch({super.key, required this.value, required this.onChanged});
  @override
  Widget build(BuildContext context) => StudiphePressFeedback(
    child: SizedBox(
      width: 40,
      height: 28,
      child: FittedBox(
        child: AppAppearance.liquidGlass
            ? glass.GlassSwitch(
                value: value,
                onChanged: onChanged,
                activeColor: AppUi.primary,
              )
            : Switch(
                value: value,
                onChanged: onChanged,
                activeTrackColor: AppUi.primary,
                activeThumbColor: Colors.white,
                inactiveTrackColor: AppUi.of(context).border,
                inactiveThumbColor: Colors.white,
                trackOutlineColor: const WidgetStatePropertyAll(
                  Colors.transparent,
                ),
              ),
      ),
    ),
  );
}

/// Shared primary action surface for capture, import/save and start actions.
class AppPrimaryActionButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget child;
  final double? width;
  final double height;
  final EdgeInsetsGeometry padding;
  const AppPrimaryActionButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.width,
    this.height = 48,
    this.padding = const EdgeInsets.symmetric(horizontal: 18),
  });

  @override
  Widget build(BuildContext context) => StudipheGlassButton(
    onTap: onPressed ?? () {},
    enabled: onPressed != null,
    width: width,
    height: height,
    color: AppUi.primary.withValues(alpha: onPressed == null ? .3 : .9),
    child: Padding(
      padding: padding,
      child: IconTheme(
        data: const IconThemeData(color: Colors.white, size: 18),
        child: DefaultTextStyle.merge(
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
          child: _AppButtonInk(preserve: true, child: child),
        ),
      ),
    ),
  );
}

class AppStartQuizButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget icon;
  final Widget label;
  final ButtonStyle? style;
  const AppStartQuizButton({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.label,
    this.style,
  });
  @override
  Widget build(BuildContext context) => AppPrimaryActionButton(
    onPressed: onPressed,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [icon, const SizedBox(width: 8), Flexible(child: label)],
    ),
  );
}

/// Pull to refresh on pages that explicitly opt in.
/// Listener observes pointers without taking the child's gesture recognizers.
class AppRefreshFrame extends StatefulWidget {
  final Widget child;
  final Future<void> Function() onRefresh;
  final bool headerOnly;
  const AppRefreshFrame({
    super.key,
    required this.child,
    required this.onRefresh,
    this.headerOnly = false,
  });
  @override
  State<AppRefreshFrame> createState() => _AppRefreshFrameState();
}

class _AppRefreshFrameState extends State<AppRefreshFrame> {
  Offset? _start;
  double _pull = 0;
  bool _atTop = true, _busy = false;
  int? _pointer;
  Future<void> _refresh() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _pull = 0;
    });
    try {
      await SupabaseSyncService.instance.catchUpAccountChanges();
      if (mounted) await widget.onRefresh();
    } catch (_) {
      if (mounted) showAppToast(context, 'Chưa làm mới được. Hãy thử lại.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: AppUi.theme(context, AiUiColors.of(context)),
    child: AppUi(
      colors: AiUiColors.of(context),
      child: Listener(
        onPointerDown: (event) {
          if (_pointer != null) {
            _start = null;
            setState(() => _pull = 0);
            return;
          }
          if (StudiphePressFeedback.controlPointers.contains(event.pointer) ||
              _busy ||
              ModalRoute.of(context)?.isCurrent != true ||
              FocusManager.instance.primaryFocus?.hasFocus == true &&
                  MediaQuery.viewInsetsOf(context).bottom > 0)
            return;
          if (FocusManager.instance.primaryFocus?.context
                  ?.findAncestorStateOfType<EditableTextState>() !=
              null)
            return;
          _pointer = event.pointer;
          // Reading/drawing/editing areas lower on the page retain their gestures.
          if ((!widget.headerOnly || event.localPosition.dy < 180) && _atTop)
            _start = event.position;
        },
        onPointerMove: (event) {
          if (_start == null || event.pointer != _pointer || _busy) return;
          final delta = event.position - _start!;
          if (!_atTop || delta.dx.abs() > 45 || delta.dy < -8) {
            _start = null;
            return;
          }
          setState(() => _pull = delta.dy.clamp(0, 160));
        },
        onPointerUp: (event) {
          if (event.pointer != _pointer) return;
          final armed = _start != null && _pull >= 110;
          _pointer = null;
          _start = null;
          if (armed) {
            unawaited(_refresh());
          } else if (_pull != 0) {
            setState(() => _pull = 0);
          }
        },
        onPointerCancel: (_) {
          _pointer = null;
          _start = null;
          if (mounted) setState(() => _pull = 0);
        },
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification.depth == 0 &&
                notification.metrics.axis == Axis.vertical) {
              _atTop =
                  notification.metrics.pixels <=
                  notification.metrics.minScrollExtent + 1;
            }
            return false;
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              widget.child,
              if (_busy || _pull > 24)
                Positioned(
                  top: MediaQuery.paddingOf(context).top + 8,
                  left: 0,
                  right: 0,
                  child: IgnorePointer(
                    child: Center(
                      child: Material(
                        color: AppUi.of(context).panel2,
                        shape: const CircleBorder(),
                        elevation: 3,
                        child: Padding(
                          padding: const EdgeInsets.all(9),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppUi.of(context).blue,
                              value: _busy ? null : (_pull / 110).clamp(0, 1),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
