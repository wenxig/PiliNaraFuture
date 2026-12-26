import 'package:pilinarafuture/common/app_motion.dart';

import 'dart:math' as math;

import 'package:pilinarafuture/common/widgets/slotted_layout_helper.dart';
import 'package:flutter/rendering.dart'
    show ChildLayoutHelper, RenderObjectVisitor;
import 'package:material_ui/material_ui.dart';

enum MainType { sideBar, bottomNav, body }

/// 动画的进度由 MainLayout 同时用于底栏位置和正文占位。
class BottomNavHideTransition extends StatelessWidget {
  const BottomNavHideTransition({
    super.key,
    required this.shown,
    required this.builder,
  });

  final bool shown;
  final ValueWidgetBuilder<double> builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: shown ? 0.0 : 1.0),
    duration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.layout,
    curve: AppMotion.move,
    builder: builder,
  );
}

class MainLayout
    extends SlottedMultiChildRenderObjectWidget<MainType, RenderBox> {
  const MainLayout({
    super.key,
    required this.sideBar,
    required this.bottomNav,
    required this.body,
    this.reserveForBottomNav = false,
    this.bottomNavGap = 0,
    this.bottomNavHiddenFraction = 0,
    this.bottomSafeArea = 0,
  });

  final Widget? sideBar;
  final Widget? bottomNav;
  final Widget body;

  /// 让 body 底部为底栏腾出空间。
  ///
  /// 上游把 bottomNav 直接叠在 body 之上、body 高度仍是满屏，
  /// 于是列表最后一行 / 卡片底部会被胶囊或满宽底栏盖住。
  /// 开启后根据底栏的实测高度和可见比例收缩 body，
  /// 悬浮胶囊与满宽 NavigationBar 都使用当前布局的真实尺寸。
  final bool reserveForBottomNav;

  /// 在底栏高度之上再留一点呼吸空间（悬浮胶囊用，满宽底栏给 0）。
  final double bottomNavGap;

  /// 底栏向下滑出的比例，0 为完整显示，1 为完全收起。
  final double bottomNavHiddenFraction;

  /// 即使底栏完全收起，正文仍需避开的系统底部安全区。
  final double bottomSafeArea;

  @override
  Iterable<MainType> get slots => MainType.values;

  @override
  Widget? childForSlot(slot) => switch (slot) {
    .sideBar => sideBar,
    .bottomNav => bottomNav,
    .body => body,
  };

  @override
  SlottedContainerRenderObjectMixin<MainType, RenderBox> createRenderObject(
    BuildContext context,
  ) {
    return _RenderMainLayout(
      reserveForBottomNav: reserveForBottomNav,
      bottomNavGap: bottomNavGap,
      bottomNavHiddenFraction: bottomNavHiddenFraction,
      bottomSafeArea: bottomSafeArea,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderMainLayout renderObject,
  ) {
    super.updateRenderObject(context, renderObject);
    renderObject
      ..reserveForBottomNav = reserveForBottomNav
      ..bottomNavGap = bottomNavGap
      ..bottomNavHiddenFraction = bottomNavHiddenFraction
      ..bottomSafeArea = bottomSafeArea;
  }
}

class _RenderMainLayout extends RenderBox
    with
        SlottedContainerRenderObjectMixin<MainType, RenderBox>,
        SlottedLayoutMixin {
  _RenderMainLayout({
    bool reserveForBottomNav = false,
    double bottomNavGap = 0,
    double bottomNavHiddenFraction = 0,
    double bottomSafeArea = 0,
  }) : _reserveForBottomNav = reserveForBottomNav,
       _bottomNavGap = bottomNavGap,
       _bottomNavHiddenFraction = bottomNavHiddenFraction.clamp(0.0, 1.0),
       _bottomSafeArea = bottomSafeArea;

  bool _reserveForBottomNav;
  bool get reserveForBottomNav => _reserveForBottomNav;
  set reserveForBottomNav(bool value) {
    if (_reserveForBottomNav == value) return;
    _reserveForBottomNav = value;
    markNeedsLayout();
  }

  double _bottomNavGap;
  double get bottomNavGap => _bottomNavGap;
  set bottomNavGap(double value) {
    if (_bottomNavGap == value) return;
    _bottomNavGap = value;
    markNeedsLayout();
  }

  double _bottomNavHiddenFraction;
  set bottomNavHiddenFraction(double value) {
    final fraction = value.clamp(0.0, 1.0);
    if (_bottomNavHiddenFraction == fraction) return;
    if ((_bottomNavHiddenFraction == 1) != (fraction == 1)) {
      markNeedsSemanticsUpdate();
    }
    _bottomNavHiddenFraction = fraction;
    markNeedsLayout();
  }

  double _bottomSafeArea;
  set bottomSafeArea(double value) {
    if (_bottomSafeArea == value) return;
    _bottomSafeArea = value;
    markNeedsLayout();
  }

  RenderBox? get sideBar => childForSlot(.sideBar);
  RenderBox? get bottomNav => childForSlot(.bottomNav);
  RenderBox get body => childForSlot(.body)!;

  @override
  Iterable<MainType> get slots => MainType.values;

  @override
  void performLayout() {
    final constraints = this.constraints;
    size = constraints.biggest;

    final Offset bodyOffset;
    final BoxConstraints bodyConstraints;

    final sideBar = this.sideBar;
    if (sideBar != null) {
      final sideBarWidth = ChildLayoutHelper.layoutChild(
        sideBar,
        BoxConstraints.tightFor(height: constraints.maxHeight),
      ).width;
      setOffset(sideBar, .zero);

      bodyOffset = Offset(sideBarWidth, 0);
      bodyConstraints = BoxConstraints.tightFor(
        width: constraints.maxWidth - sideBarWidth,
        height: constraints.maxHeight,
      );
    } else {
      double reserve = 0;
      final bottomNav = this.bottomNav;
      if (bottomNav != null) {
        final bottomNavSize = ChildLayoutHelper.layoutChild(
          bottomNav,
          constraints.loosen(),
        );
        final shown = 1 - _bottomNavHiddenFraction;
        setOffset(
          bottomNav,
          Offset(
            (constraints.maxWidth - bottomNavSize.width) / 2,
            constraints.maxHeight - bottomNavSize.height * shown,
          ),
        );
        if (_reserveForBottomNav) {
          final clearance = ((bottomNavSize.height + _bottomNavGap) * shown)
              .clamp(0.0, constraints.maxHeight * 0.45);
          // 底栏滑出屏幕后不再占位，但正文不能进入系统手势区域。
          reserve = math.max(
            clearance,
            _bottomSafeArea.clamp(0.0, constraints.maxHeight),
          );
        }
      }

      bodyOffset = .zero;
      bodyConstraints = BoxConstraints.tightFor(
        width: constraints.maxWidth,
        height: constraints.maxHeight - reserve,
      );
    }

    final body = this.body..layout(bodyConstraints);
    setOffset(body, bodyOffset);
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    void doPaint(RenderBox? child) {
      if (child != null) {
        context.paintChild(child, getOffset(child) + offset);
      }
    }

    doPaint(sideBar);
    doPaint(body);
    if (_bottomNavHiddenFraction < 1) doPaint(bottomNav);
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    for (final slot in slots) {
      if (slot == .bottomNav && _bottomNavHiddenFraction == 1) continue;
      if (childForSlot(slot) case final child?) visitor(child);
    }
  }
}
