import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

/// Local motion adaptation of liquid_glass_tab_bar 0.1.0-dev.10 (MIT).
/// Keeps the glass builders, with direct dragging and no spring or resizing.
class DropletTrack extends StatefulWidget {
  const DropletTrack({
    super.key,
    required this.slotCount,
    required this.selectedSlot,
    required this.onSlotSelected,
    required this.itemBuilder,
    required this.capsuleHeight,
    required this.indicatorBuilder,
    this.indicatorBelowBuilder,
    this.onSlotTap,
    this.maxOverhang = 0,
    this.minGlassHeight = 0,
    this.onActiveChanged,
  }) : assert(slotCount >= 2);

  final int slotCount;
  final int selectedSlot;
  final ValueChanged<int> onSlotSelected;
  final Widget Function(BuildContext, int, bool) itemBuilder;
  final double capsuleHeight;
  final Widget Function(BuildContext, double) indicatorBuilder;
  final Widget Function(BuildContext, double)? indicatorBelowBuilder;
  final bool Function(int)? onSlotTap;
  final double maxOverhang;
  final double minGlassHeight;
  final ValueChanged<bool>? onActiveChanged;

  @override
  State<DropletTrack> createState() => _DropletTrackState();
}

class _DropletTrackState extends State<DropletTrack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 140),
    value: 1,
  );
  late double _from = widget.selectedSlot.toDouble();
  late double _to = _from;
  double? _dragPosition;
  double _dragOrigin = 0, _pointerOrigin = 0;

  double get _position =>
      _dragPosition ??
      _from + (_to - _from) * Curves.easeOutCubic.transform(_slide.value);

  @override
  void didUpdateWidget(covariant DropletTrack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.slotCount != oldWidget.slotCount) {
      _slide.stop();
      _dragPosition = null;
      _from = _to = widget.selectedSlot.toDouble();
      _slide.value = 1;
    } else if (widget.selectedSlot != oldWidget.selectedSlot &&
        _dragPosition == null &&
        _to != widget.selectedSlot.toDouble()) {
      _settle(widget.selectedSlot);
    }
  }

  void _settle(int slot) {
    final from = _position;
    _slide.stop();
    _from = from;
    _to = slot.toDouble();
    _dragPosition = null;
    if (MediaQuery.disableAnimationsOf(context) || (_from - _to).abs() < .001) {
      _slide.value = 1;
    } else {
      _slide.forward(from: 0);
    }
  }

  void _select(int slot, {bool notifySame = false}) {
    final intercepted = widget.onSlotTap?.call(slot) ?? false;
    setState(() => _settle(intercepted ? widget.selectedSlot : slot));
    widget.onActiveChanged?.call(false);
    if (!intercepted && (notifySame || slot != widget.selectedSlot)) {
      widget.onSlotSelected(slot);
    }
  }

  void _cancelDrag() {
    // Losing the gesture arena to a tap must not undo that tap's selection.
    if (_dragPosition == null) return;
    setState(() => _settle(widget.selectedSlot));
    widget.onActiveChanged?.call(false);
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, bounds) {
          final slotWidth = bounds.maxWidth / widget.slotCount;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onHorizontalDragStart: (event) {
              _dragOrigin = _position;
              _pointerOrigin = event.localPosition.dx;
              _slide.stop();
              setState(() => _dragPosition = _dragOrigin);
              widget.onActiveChanged?.call(true);
            },
            onHorizontalDragUpdate: (event) {
              if (slotWidth <= 0) return;
              setState(() => _dragPosition = (_dragOrigin +
                      (event.localPosition.dx - _pointerOrigin) / slotWidth)
                  .clamp(0.0, (widget.slotCount - 1).toDouble()));
            },
            onHorizontalDragEnd: (_) =>
                _select(_position.round().clamp(0, widget.slotCount - 1)),
            onHorizontalDragCancel: _cancelDrag,
            child: AnimatedBuilder(
              animation: _slide,
              builder: (context, _) {
                final position =
                    _position.clamp(0.0, (widget.slotCount - 1).toDouble());
                final left = slotWidth * position - widget.maxOverhang;
                final width = slotWidth + 2 * widget.maxOverhang;
                final top = (bounds.maxHeight - widget.capsuleHeight) / 2;
                final glass = _dragPosition != null ? 1.0 : 1 - _slide.value;
                final rect =
                    Rect.fromLTWH(left, top, width, widget.capsuleHeight);
                Widget capsule(Widget child) => Positioned(
                      left: left,
                      top: top,
                      width: width,
                      height: widget.capsuleHeight,
                      child: IgnorePointer(child: child),
                    );
                return Stack(clipBehavior: Clip.none, children: [
                  if (widget.indicatorBelowBuilder != null)
                    capsule(widget.indicatorBelowBuilder!(context, glass)),
                  Row(children: [
                    for (var i = 0; i < widget.slotCount; i++)
                      Expanded(
                          child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _select(i, notifySame: true),
                        child: widget.itemBuilder(context, i, false),
                      )),
                  ]),
                  Positioned.fill(
                      child: IgnorePointer(
                          child: ClipPath(
                    clipper: _CapsuleClipper(rect),
                    child: Row(children: [
                      for (var i = 0; i < widget.slotCount; i++)
                        Expanded(
                            child: ExcludeSemantics(
                                child: widget.itemBuilder(context, i, true))),
                    ]),
                  ))),
                  capsule(widget.indicatorBuilder(context, glass)),
                ]);
              },
            ),
          );
        },
      );
}

class _CapsuleClipper extends CustomClipper<Path> {
  final Rect rect;
  const _CapsuleClipper(this.rect);
  @override
  Path getClip(Size size) => Path()
    ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)));
  @override
  bool shouldReclip(_CapsuleClipper oldClipper) => rect != oldClipper.rect;
}
