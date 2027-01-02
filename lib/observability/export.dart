import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:pilinarafuture/observability/report.dart';

/// No storage, account, log or device service is reachable from this encoder.
Uint8List encodeReport(PerformanceReport report) => utf8.encode(
  jsonEncode({
    'platform': kIsWeb ? 'web' : defaultTargetPlatform.name,
    'build': kReleaseMode ? 'release' : (kProfileMode ? 'profile' : 'debug'),
    ...report.toJson(),
  }),
);
