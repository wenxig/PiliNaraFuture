import 'package:flutter/widgets.dart';
import 'package:pilinarafuture/common/app_motion.dart';

Future<bool> revealVideoReply(
  ScrollPosition position,
  GlobalKey targetKey,
  bool Function() active,
) async {
  // SliverList 只构建可见区域附近的评论。逐屏推进，直到可以测量目标。
  while (active() && targetKey.currentContext == null) {
    if (!position.hasContentDimensions ||
        position.extentAfter <= 0 ||
        position.viewportDimension <= 0 ||
        position.isScrollingNotifier.value) {
      return false;
    }
    position.jumpTo(
      position.pixels +
          position.viewportDimension.clamp(0, position.extentAfter),
    );
    await WidgetsBinding.instance.endOfFrame;
  }
  if (!active()) return false;
  final target = targetKey.currentContext?.findRenderObject();
  if (target == null || !target.attached) return false;
  await position.ensureVisible(
    target,
    alignment: 0.15,
    duration: AppMotion.reduced ? Duration.zero : AppMotion.layout,
    curve: AppMotion.out,
  );
  return active() && target.attached;
}
