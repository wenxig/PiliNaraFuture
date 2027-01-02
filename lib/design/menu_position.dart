import 'package:flutter/widgets.dart';

RelativeRect menuPosition(Offset offset) {
  return .fromLTRB(offset.dx, offset.dy, offset.dx, 0);
}
