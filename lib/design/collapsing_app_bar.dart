import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';

class HeaderStretch extends InheritedWidget {
  const HeaderStretch({super.key, required this.extent, required super.child});
  final double extent;

  static double of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<HeaderStretch>()?.extent ?? 0;

  @override
  bool updateShouldNotify(HeaderStretch oldWidget) =>
      oldWidget.extent != extent;
}

/// A vertical pinned toolbar over a live, intrinsically variable header.
/// Measure the real content once per layout change. A second prototype would
/// duplicate the profile pager, its image requests and its scroll position.
class CollapsingAppBar extends StatelessWidget {
  const CollapsingAppBar({
    super.key,
    required this.title,
    required this.flexibleSpace,
    this.actions,
    this.onCollapseDistance,
  });

  final Widget title;
  final Widget flexibleSpace;
  final List<Widget>? actions;
  final ValueChanged<double>? onCollapseDistance;

  @override
  Widget build(BuildContext context) {
    final minimum = MediaQuery.viewPaddingOf(context).top + kToolbarHeight + 1;
    final surface =
        AppBarTheme.of(context).backgroundColor ??
        ColorScheme.of(context).surface;
    final duration = AppMotion.duration(context, AppMotion.title);
    Widget toolbar(bool collapsed) => SizedBox(
      height: minimum,
      child: AppBar(
        forceMaterialTransparency: !collapsed,
        backgroundColor: surface,
        elevation: 0,
        actions: actions,
        title: IgnorePointer(
          ignoring: !collapsed,
          child: ExcludeSemantics(
            excluding: !collapsed,
            child: AnimatedOpacity(
              opacity: collapsed ? 1 : 0,
              duration: duration,
              curve: AppMotion.out,
              child: title,
            ),
          ),
        ),
      ),
    );
    // A scroll tick changes the available height. Reuse the same toolbar
    // element, only updating its configuration at the pinning boundary.
    late final expanded = toolbar(false);
    late final pinned = toolbar(true);
    return _Header(
      configuration: (
        minimum: minimum,
        reduced: MediaQuery.disableAnimationsOf(context),
        surface: surface,
        onCollapseDistance: onCollapseDistance,
      ),
      space: Material(color: surface, child: flexibleSpace),
      toolbar: LayoutBuilder(
        builder: (_, bounds) => bounds.hasTightHeight ? pinned : expanded,
      ),
    );
  }
}

typedef _Configuration = ({
  double minimum,
  bool reduced,
  Color surface,
  ValueChanged<double>? onCollapseDistance,
});

enum _Slot { space, toolbar }

class _Header extends SlottedMultiChildRenderObjectWidget<_Slot, RenderBox> {
  const _Header({
    required this.configuration,
    required this.space,
    required this.toolbar,
  });

  final _Configuration configuration;
  final Widget space;
  final Widget toolbar;

  @override
  Iterable<_Slot> get slots => _Slot.values;

  @override
  Widget childForSlot(_Slot slot) => switch (slot) {
    .space => space,
    .toolbar => toolbar,
  };

  @override
  _RenderHeader createRenderObject(BuildContext context) =>
      _RenderHeader(configuration);

  @override
  void updateRenderObject(BuildContext context, _RenderHeader renderObject) {
    renderObject.configuration = configuration;
  }
}

class _RenderHeader extends RenderSliver
    with
        SlottedContainerRenderObjectMixin<_Slot, RenderBox>,
        RenderSliverHelpers {
  _RenderHeader(this._configuration);
  _Configuration _configuration;

  set configuration(_Configuration value) {
    if (_configuration == value) return;
    if (_configuration.onCollapseDistance != value.onCollapseDistance) {
      _lastDistance = null;
    }
    _configuration = value;
    markNeedsLayout();
  }

  RenderBox get _space => childForSlot(.space)!;
  RenderBox get _toolbar => childForSlot(.toolbar)!;
  final _clip = LayerHandle<ClipRectLayer>();
  final _fade = LayerHandle<OpacityLayer>();
  double? _lastDistance;
  double _translation = 0;
  int _alpha = 255;

  @override
  bool get alwaysNeedsCompositing => _alpha > 0 && _alpha < 255;

  @override
  void performLayout() {
    final c = constraints;
    assert(c.axisDirection == AxisDirection.down);
    final minimum = _configuration.minimum;
    _space.layout(c.asBoxConstraints(), parentUsesSize: true);
    final expanded = math.max(minimum, _space.size.height);
    final distance = expanded - minimum;
    if (_lastDistance != distance) {
      _lastDistance = distance;
      _configuration.onCollapseDistance?.call(distance);
    }
    final shrink = math.min(distance, c.scrollOffset);
    final visible = shrink == distance
        ? minimum
        : math.max(minimum, expanded - shrink);
    _toolbar.layout(c.asBoxConstraints(minExtent: minimum, maxExtent: visible));
    final available = math.max(0.0, c.remainingPaintExtent - c.overlap);
    final laidOut = (expanded - c.scrollOffset).clamp(0.0, available);
    geometry = SliverGeometry(
      scrollExtent: expanded,
      paintOrigin: c.overlap,
      paintExtent: math.min(visible, available),
      layoutExtent: laidOut,
      maxPaintExtent: expanded,
      maxScrollObstructionExtent: minimum,
      cacheExtent: calculateCacheOffset(c, from: 0, to: expanded),
      hasVisualOverflow: true,
    );
    final composited = alwaysNeedsCompositing;
    final previous = _alpha;
    _translation = _configuration.reduced ? 0 : -shrink / 4;
    final fadeRange = math.min(kToolbarHeight, distance);
    _alpha = fadeRange == 0
        ? 0
        : (255 * ((visible - minimum) / fadeRange).clamp(0, 1)).round();
    if (composited != alwaysNeedsCompositing) {
      markNeedsCompositingBitsUpdate();
    }
    if ((_alpha == 0) != (previous == 0)) markNeedsSemanticsUpdate();
  }

  @override
  double childMainAxisPosition(RenderBox child) =>
      child == _space ? _translation : 0;

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) =>
      applyPaintTransformForBoxChild(child, transform);

  @override
  bool hitTestChildren(
    SliverHitTestResult result, {
    required double mainAxisPosition,
    required double crossAxisPosition,
  }) {
    bool hit(RenderBox child) => hitTestBoxChild(
      BoxHitTestResult.wrap(result),
      child,
      mainAxisPosition: mainAxisPosition,
      crossAxisPosition: crossAxisPosition,
    );
    return hit(_toolbar) || (_alpha > 0 && hit(_space));
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    visitor(_toolbar);
    if (_alpha > 0) visitor(_space);
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    if (geometry != null && geometry!.layoutExtent < _configuration.minimum) {
      config.addTagForChildren(RenderViewport.excludeFromScrolling);
    }
  }

  @override
  Rect? describeApproximatePaintClip(RenderObject child) =>
      child == _space ? paintBounds : null;

  void _paintSpace(PaintingContext context, Offset offset) =>
      context.paintChild(_space, offset + Offset(0, _translation));

  void _paintBackdrop(PaintingContext context, Offset offset) {
    if (_alpha < 255) {
      context.canvas.drawRect(
        paintBounds.shift(offset),
        Paint()..color = _configuration.surface,
      );
      _fade.layer = context.pushOpacity(
        offset,
        _alpha,
        _paintSpace,
        oldLayer: _fade.layer,
      );
    } else {
      _fade.layer = null;
      _paintSpace(context, offset);
    }
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (!geometry!.visible) return;
    if (_alpha == 0) {
      _clip.layer = null;
      _fade.layer = null;
    } else if (_space.size.height <= geometry!.paintExtent) {
      _clip.layer = null;
      _paintBackdrop(context, offset);
    } else {
      _clip.layer = context.pushClipRect(
        needsCompositing,
        offset,
        paintBounds,
        _paintBackdrop,
        oldLayer: _clip.layer,
      );
    }
    context.paintChild(_toolbar, offset);
  }

  @override
  void dispose() {
    _clip.layer = null;
    _fade.layer = null;
    super.dispose();
  }
}
