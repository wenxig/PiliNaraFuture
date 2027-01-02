import 'dart:async';

import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/reveal.dart';
import 'package:pilinarafuture/design/motion/tokens.dart';

/// Streaming text only changes scroll position when it changes layout. Gestures
/// and a deliberate "latest" command own the position until they finish.
final class ConversationScroll extends ScrollController {
  ConversationScroll({required this.automatic})
    : super(keepScrollOffset: false) {
    addListener(_readIntent);
  }

  final bool Function() automatic;
  static const _nearEnd = 100.0;
  final _following = ValueNotifier(true);
  final _pointers = <int>{};
  bool _pending = false;
  bool _disposed = false;
  bool get following => _following.value;

  void reset({bool following = true}) {
    _following.value = following;
    _pending = false;
  }

  void _readIntent() {
    final current = positions.singleOrNull;
    if (current != null) _track(current.userScrollDirection);
  }

  void _track(ScrollDirection direction) {
    if (direction == ScrollDirection.forward) {
      _following.value = false;
      _pending = false;
    } else if (direction == ScrollDirection.reverse &&
        position.extentAfter <= _nearEnd) {
      _following.value = true;
    }
  }

  /// Transfer just the unconsumed part of a nested reasoning scroll.
  void scrollBy(double delta) {
    if (!hasClients || delta == 0) return;
    final target = (position.pixels + delta)
        .clamp(
          position.minScrollExtent,
          position.maxScrollExtent,
        )
        .toDouble();
    if (target == position.pixels) return;
    jumpTo(target);
    _track(delta > 0 ? ScrollDirection.reverse : ScrollDirection.forward);
  }

  Future<void> latest({required bool reduced}) async {
    if (!hasClients || !position.hasContentDimensions) return;
    reset();
    final current = position;
    if (reduced) {
      current.jumpTo(current.maxScrollExtent);
      return;
    }
    await current.animateTo(
      current.maxScrollExtent,
      duration: AppMotion.standard,
      curve: AppMotion.out,
    );
    if (!_disposed && positions.singleOrNull == current) _flush();
  }

  void _flush() {
    if (_disposed || !_pending || !following || _pointers.isNotEmpty) return;
    final current = positions.singleOrNull;
    if (current == null ||
        !current.hasContentDimensions ||
        current.isScrollingNotifier.value) {
      return;
    }
    _pending = false;
    if (!automatic()) {
      if (current.extentAfter > _nearEnd) _following.value = false;
    } else if (current.extentAfter > 0) {
      current.jumpTo(current.maxScrollExtent);
    }
  }

  bool _metrics(ScrollMetricsNotification event) {
    if (event.depth == 0 && following) {
      _pending = true;
      _flush();
    }
    return false;
  }

  void _release(PointerEvent event) {
    _pointers.remove(event.pointer);
    // Allow the scrollable to settle its drag activity before checking idle.
    if (_pending) scheduleMicrotask(_flush);
  }

  @override
  void detach(ScrollPosition position) {
    super.detach(position);
    _pointers.clear();
    _pending = false;
    _insetDelta = 0;
  }

  @override
  void dispose() {
    _disposed = true;
    _following.dispose();
    super.dispose();
  }

  double _insetDelta = 0;
  void shiftOrigin(double delta) {
    if (hasClients) _insetDelta += delta;
  }

  late final ScrollPhysics physics = _OriginPhysics(this);
}

/// During a toolbar collapse the list's top edge moves. Compensate in Flutter's
/// layout phase, where the actual new scroll range is known.
final class _OriginPhysics extends ScrollPhysics {
  const _OriginPhysics(this.scroll, {super.parent});
  final ConversationScroll scroll;

  @override
  _OriginPhysics applyTo(ScrollPhysics? ancestor) =>
      _OriginPhysics(scroll, parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    final delta = scroll._insetDelta;
    scroll._insetDelta = 0;
    if (delta != 0 && !oldPosition.outOfRange) {
      return (newPosition.pixels + delta)
          .clamp(newPosition.minScrollExtent, newPosition.maxScrollExtent)
          .toDouble();
    }
    return super.adjustPositionForNewDimensions(
      oldPosition: oldPosition,
      newPosition: newPosition,
      isScrolling: isScrolling,
      velocity: velocity,
    );
  }
}

class ConversationList extends StatelessWidget {
  const ConversationList({
    super.key,
    required this.scroll,
    this.tooltip,
    required this.child,
  });
  final ConversationScroll scroll;
  final String? tooltip;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final list = NotificationListener<ScrollMetricsNotification>(
      onNotification: scroll._metrics,
      child: NotificationListener<ScrollEndNotification>(
        onNotification: (event) {
          if (event.depth == 0 && scroll._pending) {
            scheduleMicrotask(scroll._flush);
          }
          return false;
        },
        child: Listener(
          onPointerDown: (event) => scroll._pointers.add(event.pointer),
          onPointerUp: scroll._release,
          onPointerCancel: scroll._release,
          child: child,
        ),
      ),
    );
    if (tooltip == null) return list;
    return Stack(
      children: [
        list,
        Positioned(
          right: 16,
          bottom: 16,
          child: ValueListenableBuilder<bool>(
            valueListenable: scroll._following,
            builder: (context, following, child) => Reveal(
              visible: !following,
              child: child!,
            ),
            child: FloatingActionButton.small(
              heroTag: null,
              tooltip: tooltip,
              onPressed: () => scroll.latest(
                reduced: MediaQuery.disableAnimationsOf(context),
              ),
              child: const Icon(Icons.keyboard_arrow_down_rounded),
            ),
          ),
        ),
      ],
    );
  }
}
