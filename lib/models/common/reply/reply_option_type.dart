import 'package:pilinarafuture/i18n/strings.dart';

import 'package:material_design_icons_flutter/material_design_icons_flutter.dart';
import 'package:material_ui/material_ui.dart';

enum ReplyOptionType {
  allow('models.replyOptionType.allow'),
  close('models.replyOptionType.close'),
  choose('models.replyOptionType.choose');

  String get title => tr(_titleKey);
  final String _titleKey;
  const ReplyOptionType(this._titleKey);

  IconData get iconData => switch (this) {
    ReplyOptionType.allow => MdiIcons.commentTextOutline,
    ReplyOptionType.close => MdiIcons.commentOffOutline,
    ReplyOptionType.choose => MdiIcons.commentProcessingOutline,
  };
}
