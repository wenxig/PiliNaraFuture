import 'package:pilinarafuture/i18n/strings.dart';

import 'package:pilinarafuture/pages/later/child_view.dart';
import 'package:material_ui/material_ui.dart';

enum LaterViewType {
  all(0, 'models.laterViewType.all'),
  // toView(1, '未看'),
  unfinished(2, 'models.laterViewType.unfinished')
  // viewed(3, '已看完'),
  ;

  Widget get page => LaterViewChildPage(laterViewType: this);

  final int type;
  String get title => tr(_titleKey);
  final String _titleKey;
  const LaterViewType(this.type, this._titleKey);
}
