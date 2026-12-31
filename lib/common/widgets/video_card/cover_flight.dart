import 'dart:async';

import 'package:get/get.dart' show Get, GetNavigation, Transition;
import 'package:material_ui/material_ui.dart';

/// Keep the tapped cover attached to this one async lookup, even when two
/// playlist or episode requests complete in the opposite order.
class VideoCardFlight {
  VideoCardFlight(BuildContext context, String? source)
    : tag = coverFlightTag(context, source);

  final String? tag;
  Widget cover(Widget child) => flightCover(tag, child);

  VoidCallback? tap(VoidCallback? open) {
    if (open == null || tag == null) return open;
    return () => runZoned(open, zoneValues: {_key: _PendingCover(tag!)});
  }

  static final _key = Object();

  static String? takeTag() {
    final pending = Zone.current[_key] as _PendingCover?;
    final tag = pending?.tag;
    pending?.tag = null;
    return tag;
  }
}

class _PendingCover {
  _PendingCover(this.tag);
  String? tag;
}

// The same video may appear twice. Keep the identity across card rebuilds
// without retaining the source element in navigation history.
final _cards = Expando<int>();
int _serial = 0;

String? coverFlightTag(BuildContext context, String? cover) {
  if (cover == null ||
      cover.isEmpty ||
      MediaQuery.disableAnimationsOf(context) ||
      Get.defaultTransition == Transition.noTransition) {
    return null;
  }
  final id = _cards[context] ??= ++_serial;
  return 'video-cover/$id/$cover';
}

Widget flightCover(String? tag, Widget child) => tag == null
    ? child
    : Hero(
        tag: tag,
        placeholderBuilder: (_, _, child) => child,
        flightShuttleBuilder: _fly,
        child: child,
      );

// Only the cover flies. The live player stays mounted and receives input.
Widget playerCoverTarget(String tag) => IgnorePointer(
  child: Hero(
    tag: tag,
    flightShuttleBuilder: _fly,
    child: const SizedBox.expand(),
  ),
);

Widget _fly(
  BuildContext context,
  Animation<double> animation,
  HeroFlightDirection direction,
  BuildContext from,
  BuildContext to,
) {
  final card = direction == HeroFlightDirection.push ? from : to;
  return IgnorePointer(
    child: FadeTransition(
      opacity: ReverseAnimation(
        animation.drive(CurveTween(curve: const Interval(.7, 1))),
      ),
      child: (card.widget as Hero).child,
    ),
  );
}
