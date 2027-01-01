import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/gesture/horizontal_drag_gesture_recognizer.dart';
import 'package:pilinarafuture/design/motion/edge_dismiss.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/settings/settings.dart';

abstract class CommonSlidePage extends StatefulWidget {
  const CommonSlidePage({super.key, this.enableSlide = true});
  final bool enableSlide;
}

mixin CommonSlideMixin<T extends CommonSlidePage> on State<T> {
  double _width = 0;
  late ThemeData theme;
  bool get _enabled =>
      widget.enableSlide && prefs.read(K.slideDismissReplyPage);

  TabBarDragGestureRecognizer horizontalDragGestureRecognizer() =>
      TabBarDragGestureRecognizer(
        isDxAllowed: (dx) =>
            !_enabled ||
            (dx > EdgeDismiss.edge && dx < _width - EdgeDismiss.edge),
      );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    theme = Theme.of(context);
  }

  @override
  Widget build(BuildContext context) {
    if (!_enabled) return buildPage();
    return LayoutBuilder(
      builder: (context, constraints) {
        _width = constraints.maxWidth;
        return EdgeDismiss(
          width: _width,
          touchSlop: PlatformUtils.isIOS ? 5 : null,
          onDismiss: () => dismissRoute(context),
          child: buildPage(),
        );
      },
    );
  }

  Widget buildPage();
  Widget buildList();
}

typedef IsDxAllowed = bool Function(double dx);

class TabBarDragGestureRecognizer
    extends CustomHorizontalDragGestureRecognizer {
  TabBarDragGestureRecognizer({
    super.debugOwner,
    super.supportedDevices,
    super.allowedButtonsFilter,
    required this.isDxAllowed,
  });

  final IsDxAllowed isDxAllowed;

  @override
  bool isPointerAllowed(PointerEvent event) {
    return isDxAllowed(event.localPosition.dx) && super.isPointerAllowed(event);
  }
}
