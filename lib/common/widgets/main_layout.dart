import 'package:pilinarafuture/common/widgets/slotted_layout_helper.dart';
import 'package:flutter/rendering.dart' show ChildLayoutHelper;
import 'package:material_ui/material_ui.dart';

enum MainType { sideBar, bottomNav, body }

class MainLayout
    extends SlottedMultiChildRenderObjectWidget<MainType, RenderBox> {
  const MainLayout({
    super.key,
    required this.sideBar,
    required this.bottomNav,
    required this.body,
    this.reserveForBottomNav = false,
    this.bottomNavGap = 0,
  });

  final Widget? sideBar;
  final Widget? bottomNav;
  final Widget body;

  /// 让 body 底部为底栏腾出空间。
  ///
  /// 上游把 bottomNav 直接叠在 body 之上、body 高度仍是满屏，
  /// 于是列表最后一行 / 卡片底部会被胶囊或满宽底栏盖住。
  /// 开启后用 **layout 阶段实测的 bottomNavSize.height** 收缩 body，
  /// 悬浮胶囊与满宽 NavigationBar 两种形态都自动精确适配，不用猜常量。
  final bool reserveForBottomNav;

  /// 在底栏高度之上再留一点呼吸空间（悬浮胶囊用，满宽底栏给 0）。
  final double bottomNavGap;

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
      ..bottomNavGap = bottomNavGap;
  }
}

class _RenderMainLayout extends RenderBox
    with
        SlottedContainerRenderObjectMixin<MainType, RenderBox>,
        SlottedLayoutMixin {
  _RenderMainLayout({
    bool reserveForBottomNav = false,
    double bottomNavGap = 0,
  }) : _reserveForBottomNav = reserveForBottomNav,
       _bottomNavGap = bottomNavGap;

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
        setOffset(
          bottomNav,
          Offset(
            (constraints.maxWidth - bottomNavSize.width) / 2,
            constraints.maxHeight - bottomNavSize.height,
          ),
        );
        if (_reserveForBottomNav) {
          reserve = (bottomNavSize.height + _bottomNavGap).clamp(
            0.0,
            constraints.maxHeight * 0.45,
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
    doPaint(bottomNav);
  }
}
