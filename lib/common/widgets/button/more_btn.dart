import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/press_target.dart';
import 'package:pilinarafuture/i18n/strings.dart';

Widget moreTextButton({
  String? text,
  required VoidCallback onTap,
  EdgeInsets? padding,
  Color? color,
}) {
  Widget child = Text.rich(
    style: TextStyle(color: color, height: 1),
    strutStyle: const StrutStyle(leading: 0, height: 1),
    TextSpan(
      children: [
        TextSpan(text: text ?? tr('common.button.more')),
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: Icon(size: 22, color: color, Icons.keyboard_arrow_right),
        ),
      ],
    ),
  );
  if (padding != null) {
    child = Padding(padding: padding, child: child);
  }
  return PressTarget(
    behavior: HitTestBehavior.opaque,
    onTap: onTap,
    child: child,
  );
}
