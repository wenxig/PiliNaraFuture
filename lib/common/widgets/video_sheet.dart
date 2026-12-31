import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/fractionally_sized_box.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';

Future<void>? showVideoBottomSheet(
  BuildContext context, {
  required Widget child,
  ValueGetter<EdgeInsets>? padding,
  double maxWidth = 500,
}) {
  if (!context.mounted) {
    return null;
  }
  return Navigator.of(context).push(
    PublishRoute(
      pageBuilder: (context, animation, secondaryAnimation) {
        final isPortrait =
            (MediaQuery.orientationOf(context) == Orientation.portrait);
        return SafeArea(
          child: CustomFractionallySizedBox(
            maxWidth: maxWidth,
            widthFactor: isPortrait ? 1.0 : 0.5,
            heightFactor: isPortrait ? 0.7 : 1.0,
            alignment: isPortrait ? .bottomCenter : .centerRight,
            child: Padding(
              padding: isPortrait ? padding?.call() ?? .zero : .zero,
              child: child,
            ),
          ),
        );
      },
      motion: PublishMotion.adaptive,
    ),
  );
}
