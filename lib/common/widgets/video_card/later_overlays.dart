import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/video_card/watch_progress.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/later/list.dart';

extension LaterOverlays on LaterItemModel {
  Widget? get label => isCharging == true
      ? PBadge(
          text: tr('models_new.later.list.text_4997cd92'),
          top: 6.0,
          right: 6.0,
          type: .error,
        )
      : rights?.isCooperation == 1
      ? PBadge(
          text: tr('models_new.later.list.text_54af4ede'),
          top: 6.0,
          right: 6.0,
        )
      : pgcLabel != null
      ? PBadge(text: pgcLabel, top: 6.0, right: 6.0)
      : isPugv == true
      ? PBadge(
          text: tr('models_new.later.list.text_45959622'),
          top: 6.0,
          right: 6.0,
        )
      : null;

  Iterable<Widget> progressIndicator(ColorScheme colorScheme) => watchProgress(
    colors: colorScheme,
    progress: progress,
    duration: duration,
    completed: tr('models_new.later.list.text_4715b1c2'),
  );
}
