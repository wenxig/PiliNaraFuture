import 'package:flutter/gestures.dart' show VelocityTracker, kPrimaryButton;
import 'package:flutter/physics.dart' show SpringSimulation, Tolerance;
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/assets.dart';
import 'package:pilinarafuture/common/widgets/dynamic_sliver_app_bar/dynamic_sliver_app_bar.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/gallery_viewer.dart';
import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/image_preview_type.dart';
import 'package:pilinarafuture/models_new/space/space/top.dart';
import 'package:pilinarafuture/pages/member/collection/art.dart';
import 'package:pilinarafuture/pages/member/collection/pager.dart';

double collectionHeight(double width) => (width * .70).clamp(196.0, 300.0);

class CollectionHeader extends StatelessWidget {
  const CollectionHeader({
    super.key,
    required this.images,
    required this.controller,
    required this.onOpen,
    required this.height,
  });
  final List<TopImage> images;
  final PageController controller;
  final VoidCallback? onOpen;
  final double height;

  void _preview(int index) => showGallery(
    initialPage: index,
    imgList: images.map((e) => SourceModel(url: e.fullCover)).toList(),
    onPageChanged: (page) {
      if (controller.hasClients) controller.jumpToPage(page);
    },
  );

  @override
  Widget build(BuildContext context) => CollectionPager(
    images: images,
    controller: controller,
    height: height + HeaderStretch.of(context),
    header: true,
    builder: (context, index, art) {
      final image = images[index];
      return Stack(
        fit: .expand,
        children: [
          PressTarget(
            behavior: .opaque,
            onTap: () => _preview(index),
            child: Hero(
              tag: image.fullCover,
              createRectTween: (a, b) => RectTween(begin: a, end: b),
              child: art,
            ),
          ),
          const IgnorePointer(child: CollectionShade()),
          Positioned(
            bottom: 4,
            left: 110,
            right: 8,
            child: Material(
              type: .transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: onOpen == null
                    ? () => _preview(index)
                    : () {
                        final pull = context
                            .findAncestorStateOfType<_CollectionPullState>();
                        if (pull == null) {
                          onOpen!();
                        } else {
                          pull._autoPull();
                        }
                      },
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: Row(
                    mainAxisAlignment: .end,
                    children: [
                      Flexible(
                        child: Column(
                          mainAxisSize: .min,
                          crossAxisAlignment: .end,
                          children: [
                            Text(
                              image.title,
                              maxLines: 1,
                              overflow: .ellipsis,
                              style: const TextStyle(
                                fontWeight: .w600,
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                            Row(
                              mainAxisSize: .min,
                              children: [
                                if (image.number.isNotEmpty)
                                  Flexible(
                                    flex: 3,
                                    child: Text(
                                      image.number,
                                      overflow: .ellipsis,
                                      maxLines: 1,
                                      style: const TextStyle(
                                        color: Color(0xffffdf9b),
                                        fontFamily: Assets.digitalNum,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                if (onOpen != null)
                                  Flexible(
                                    flex: 2,
                                    child: Padding(
                                      padding: const EdgeInsets.only(left: 8),
                                      child: Text(
                                        tr('collection.hall'),
                                        maxLines: 1,
                                        overflow: .ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (onOpen != null)
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          if (images.length > 1)
            Positioned(
              left: 16,
              bottom: 32,
              child: IgnorePointer(
                child: Text(
                  '${index + 1} / ${images.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: .w600,
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

/// Observe the header without claiming the drag from the nested scroll view.
/// The expanded profile and tabs share the cover gesture down to the list edge.
class CollectionPull extends StatefulWidget {
  const CollectionPull({
    super.key,
    required this.child,
    required this.height,
    this.listKey,
    required this.atTop,
    required this.onOpen,
  });
  final Widget child;
  final double height;
  final GlobalKey? listKey;
  final bool Function() atTop;
  final ValueChanged<double> onOpen;

  @override
  State<CollectionPull> createState() => _CollectionPullState();
}

class _CollectionPullState extends State<CollectionPull>
    with SingleTickerProviderStateMixin {
  static const _trigger = 88.0;
  static const _enter = 144.0;
  static const _limit = 68.0;
  static const _spring = SpringDescription(
    mass: 1,
    stiffness: 625,
    damping: 50,
  );
  late final _pull = AnimationController.unbounded(vsync: this);
  int? _pointer;
  late Offset _start;
  late VelocityTracker _velocity;
  double _initial = 0;
  bool _vertical = false;

  double _stretch(double distance) {
    final over = distance - _trigger;
    return over <= 0 ? distance : _trigger + _limit * over / (_limit + over);
  }

  void _autoPull() {
    if (MediaQuery.disableAnimationsOf(context)) {
      _settle(0, open: true);
      return;
    }
    // A new pointer stops the ticker, cancelling this completion as well.
    _pull
        .animateWith(
          SpringSimulation(
            const SpringDescription(mass: 1, stiffness: 1600, damping: 80),
            _pull.value,
            _stretch(_enter),
            _pull.velocity,
            tolerance: const Tolerance(distance: 1, velocity: 40),
            snapToEnd: true,
          ),
        )
        .then((_) {
          if (mounted && _pointer == null) _settle(0, open: true);
        });
  }

  void _down(PointerDownEvent event) {
    if (_pointer != null ||
        event.buttons != kPrimaryButton ||
        !widget.atTop()) {
      return;
    }
    final list = widget.listKey?.currentContext?.findRenderObject();
    if (list is RenderBox && list.hasSize) {
      if (list.globalToLocal(event.position).dy >= 0) return;
    } else if (event.localPosition.dy > widget.height + _pull.value) {
      return;
    }
    _pointer = event.pointer;
    _start = event.position;
    _velocity = VelocityTracker.withKind(event.kind)
      ..addPosition(event.timeStamp, event.position);
    _vertical = false;
    final over = _pull.value - _trigger;
    // Invert the resistance when re-grabbing a returning cover.
    _initial = over <= 0
        ? _pull.value
        : _trigger + _limit * over / (_limit - over);
    _pull.stop();
  }

  void _move(PointerMoveEvent event) {
    if (_pointer != event.pointer) return;
    _velocity.addPosition(event.timeStamp, event.position);
    final delta = event.position - _start;
    if (!_vertical) {
      if (delta.distance < 10) return;
      if (delta.dy.abs() <= delta.dx.abs() || (delta.dy < 0 && _initial == 0)) {
        _finish(event, cancel: true);
        return;
      }
      _vertical = true;
    }
    final distance = (_initial + delta.dy).clamp(0.0, double.infinity);
    _pull.value = _stretch(distance);
    if (distance >= _enter && widget.atTop()) {
      _finish(event);
    }
  }

  void _finish(PointerEvent event, {bool cancel = false}) {
    if (event.pointer != _pointer) return;
    _pointer = null;
    final value = _pull.value;
    if (value <= 0) return;
    if (event is PointerUpEvent) {
      _velocity.addPosition(event.timeStamp, event.position);
    }
    final speed = cancel ? 0.0 : _velocity.getVelocity().pixelsPerSecond.dy;
    final resistance = 1 - ((value - _trigger) / _limit).clamp(0.0, 1.0);
    final velocity = speed * resistance * resistance;
    // Project a deliberate upward flick through the same resistance as the cover.
    final projected = speed < -100 ? value + velocity * .1 : value;
    final open =
        !cancel &&
        _vertical &&
        widget.atTop() &&
        (projected >= _trigger || (value >= 48 && speed > 900));
    _settle(velocity, open: open);
  }

  void _settle(double velocity, {required bool open}) {
    if (open) {
      // The first spring frame still has the stretched bounds for Hero measurement.
      widget.onOpen(velocity);
    }
    if (MediaQuery.disableAnimationsOf(context)) {
      _pull.value = 0;
    } else {
      _pull.animateWith(
        SpringSimulation(
          _spring,
          _pull.value,
          0,
          velocity.clamp(-2200.0, 1200.0),
          snapToEnd: true,
        ),
      );
    }
  }

  @override
  void dispose() {
    _pull.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final scheme = ColorScheme.of(context);
    return Listener(
      onPointerDown: _down,
      onPointerMove: _move,
      onPointerUp: _finish,
      onPointerCancel: (event) => _finish(event, cancel: true),
      child: AnimatedBuilder(
        animation: _pull,
        child: widget.child,
        builder: (_, child) {
          final distance = _pull.value.clamp(0.0, 160.0);
          final armed = distance >= _trigger;
          return Stack(
            fit: .expand,
            children: [
              HeaderStretch(extent: reduced ? 0 : distance, child: child!),
              if (distance > 0 && _pointer != null)
                Positioned(
                  left: 0,
                  right: 0,
                  top: widget.height - 110 + (reduced ? 0 : distance),
                  child: IgnorePointer(
                    child: Opacity(
                      opacity: (distance / 64).clamp(0.0, 1.0),
                      child: Center(
                        child: Material(
                          color: armed
                              ? scheme.primaryContainer
                              : scheme.surface,
                          borderRadius: BorderRadius.circular(24),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            child: Row(
                              mainAxisSize: .min,
                              children: [
                                Icon(
                                  armed
                                      ? Icons.collections_rounded
                                      : Icons.arrow_downward_rounded,
                                  size: 18,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    armed
                                        ? tr('collection.release')
                                        : tr('collection.pull'),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: .w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
