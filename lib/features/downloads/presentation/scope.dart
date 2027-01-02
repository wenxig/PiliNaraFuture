import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/services/download/session.dart';

extension DownloadAccess on BuildContext {
  DownloadSession get downloads => readFeature<DownloadSession>();
}
