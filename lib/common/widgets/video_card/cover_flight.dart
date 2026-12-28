import 'package:get/get.dart' show Get, GetNavigation, Transition;
import 'package:material_ui/material_ui.dart';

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
