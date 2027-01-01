import 'package:flutter/physics.dart' show SpringSimulation;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/view_safe_area.dart';

class PlayerBarTransition extends StatelessWidget {
  const PlayerBarTransition({
    super.key,
    required this.child,
    required this.controller,
    required this.isTop,
    required this.isFullScreen,
    required this.removeSafeArea,
  });

  final Widget child;
  final AnimationController controller;
  final bool isTop;
  final bool isFullScreen;
  final bool removeSafeArea;

  static const _topDecoration = LinearGradient(
    begin: Alignment.bottomCenter,
    end: Alignment.topCenter,
    colors: <Color>[
      Colors.transparent,
      Color(0xBF000000),
    ],
    tileMode: TileMode.mirror,
  );

  static const _bottomDecoration = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: <Color>[
      Colors.transparent,
      Color(0xBF000000),
    ],
    tileMode: TileMode.mirror,
  );

  @override
  Widget build(BuildContext context) {
    return PlayerControlTransition(
      controller: controller,
      offset: Offset(0, isTop ? -10 : 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: isTop ? _topDecoration : _bottomDecoration,
        ),
        child: removeSafeArea
            ? child
            : ViewSafeArea(
                left: isFullScreen,
                right: isFullScreen,
                child: child,
              ),
      ),
    );
  }
}

class PlayerControlTransition extends StatelessWidget {
  const PlayerControlTransition({
    super.key,
    required this.controller,
    required this.offset,
    required this.child,
  });

  final AnimationController controller;
  final Offset offset;
  final Widget child;

  static void setVisible(
    AnimationController controller,
    bool visible, {
    required bool reduced,
  }) {
    final target = visible ? 1.0 : 0.0;
    if (reduced) {
      controller.value = target;
      return;
    }
    if (controller.isForwardOrCompleted == visible) return;
    // 临界阻尼。中途反向时沿用当前位置和速度，退出略快。
    final spring = SpringSimulation(
      visible
          ? const SpringDescription(mass: 1, stiffness: 900, damping: 60)
          : const SpringDescription(mass: 1, stiffness: 1024, damping: 64),
      controller.value,
      target,
      controller.velocity,
      snapToEnd: true,
    );
    if (visible) {
      controller.animateWith(spring);
    } else {
      controller.animateBackWith(spring);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    return AnimatedBuilder(
      animation: controller,
      child: FadeTransition(opacity: controller, child: child),
      builder: (context, child) {
        final inactive =
            !controller.isForwardOrCompleted || controller.value == 0;
        return IgnorePointer(
          ignoring: inactive,
          child: ExcludeFocus(
            excluding: inactive,
            child: TickerMode(
              enabled: controller.value != 0,
              child: Transform.translate(
                offset: reduced ? Offset.zero : offset * (1 - controller.value),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }
}
