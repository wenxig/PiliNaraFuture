import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/build_config.dart';
import 'package:pilinarafuture/features/diagnostics/data/logs.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart';
import 'package:pilinarafuture/services/error_reporting.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/date_utils.dart';

void runApplication(Widget app) {
  if (prefs.read(K.enableLog)) {
    final customParameters = {
      'Build Time': DateFormatUtils.format(
        BuildConfig.buildTime,
        format: DateFormatUtils.longFormatDs,
      ),
      'Commit Hash': BuildConfig.commitHash,
      if (!kIsWeb)
        'MPV Api Version':
            '${NativePlayer.apiVersion >> 16}.${NativePlayer.apiVersion & 0xFFFF}',
    };
    final fileHandler = kIsWeb ? null : LocalReportHandler(diagnosticLog);

    Catcher2(
      [?fileHandler, const ConsoleHandler()],
      app,
      logger: logger,
      customParameters: customParameters,
    );
  } else {
    runApp(app);
  }
}
