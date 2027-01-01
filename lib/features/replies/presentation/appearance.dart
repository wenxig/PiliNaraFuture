import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/settings/projection.dart';
import 'package:pilinarafuture/settings/settings.dart';

typedef ReplyAppearance = ({int? lines, bool wordLinks, bool medals});

abstract final class ReplyDisplay {
  static int? lineLimit(Settings settings) {
    final lines = settings.stored(K.replyLengthLimit) ?? 6;
    return lines > 0 ? lines : null;
  }

  static ReplyAppearance _read(Settings settings) => (
    lines: lineLimit(settings),
    wordLinks: settings.read(K.enableWordRe),
    medals: settings.read(K.showMedal),
  );

  static Widget scope(Widget child) => SettingsProjection<ReplyAppearance>(
    keys: const [K.replyLengthLimit, K.enableWordRe, K.showMedal],
    read: _read,
    child: child,
  );

  // A share poster can be rendered in a separate widget tree.
  static ReplyAppearance of(BuildContext context) =>
      context.maybeWatchFeature<ReplyAppearance>() ?? _read(prefs);
}
