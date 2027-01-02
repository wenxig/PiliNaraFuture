import 'package:flutter/widgets.dart';
import 'package:super_sliver_list/super_sliver_list.dart';

import 'package:pilinarafuture/design/motion/tokens.dart';
import 'package:pilinarafuture/features/replies/presentation/highlight.dart';

/// Scroll the actual position containing the row. Shared nested controllers
/// can have several clients, so never jump all of them to the same offset.
Future<bool> revealReply(
  ScrollPosition position,
  GlobalKey targetKey,
  bool Function() active, {
  double alignment = .15,
  bool backwards = false,
}) async {
  while (active() && targetKey.currentContext == null) {
    if (!position.hasContentDimensions ||
        position.viewportDimension <= 0 ||
        position.isScrollingNotifier.value) {
      return false;
    }
    final remaining = backwards ? position.extentBefore : position.extentAfter;
    if (remaining <= 0) return false;
    final before = position.pixels;
    final step = position.viewportDimension.clamp(0, remaining);
    position.jumpTo(backwards ? before - step : before + step);
    await WidgetsBinding.instance.endOfFrame;
    if (!active() || position.pixels == before) return false;
  }
  if (!active() || position.isScrollingNotifier.value) return false;
  final context = targetKey.currentContext;
  if (context == null || !context.mounted) return false;
  final target = context.findRenderObject();
  if (target == null || !target.attached) return false;
  final reduced =
      context
          .getInheritedWidgetOfExactType<MediaQuery>()
          ?.data
          .disableAnimations ??
      AppMotion.reduced;
  await position.ensureVisible(
    target,
    alignment: alignment,
    duration: reduced ? Duration.zero : AppMotion.layout,
    curve: AppMotion.out,
  );
  return active() && target.attached;
}

/// One request per mounted list. Replacing the target invalidates all later
/// work for the previous one, including an already scheduled frame callback.
final class ReplyReveal {
  GlobalKey<ReplyHighlightState>? _key;
  Object? _target;
  void request({
    required ScrollPosition position,
    required Object target,
    required bool Function() active,
    required VoidCallback onEnd,
    ({ListController list, ScrollController scroll, int index})? indexed,
  }) {
    if (identical(_target, target)) return;
    _target = target;
    final key = _key = GlobalKey<ReplyHighlightState>();
    bool current() => identical(key, _key) && active();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (!current() ||
            !position.hasContentDimensions ||
            position.isScrollingNotifier.value) {
          return;
        }
        var backwards = false;
        if (indexed case final source?) {
          final (:scroll, :list, :index) = source;
          if (!list.isAttached || index < 0 || index >= list.numberOfItems) {
            return;
          }
          if (key.currentContext == null &&
              identical(scroll.positions.singleOrNull, position)) {
            list.jumpToItem(
              index: index,
              scrollController: scroll,
              alignment: .25,
            );
            await WidgetsBinding.instance.endOfFrame;
            if (!current() || !list.isAttached) return;
          }
          final range = list.visibleRange;
          backwards = range != null && range.$1 > index;
        }
        if (await revealReply(
              position,
              key,
              current,
              backwards: backwards,
              alignment: indexed == null ? .15 : .25,
            ) &&
            current()) {
          await key.currentState?.flash();
        }
      } finally {
        if (identical(key, _key)) {
          _target = null;
          _key = null;
          if (active()) onEnd();
        }
      }
    });
  }

  Widget row(Object target, Widget child) =>
      identical(target, _target) && _key != null
      ? ReplyHighlight(key: _key, autoStart: false, child: child)
      : child;
}
