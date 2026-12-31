import 'dart:io';

import 'package:catcher_2/model/report.dart';
import 'package:catcher_2/model/report_handler.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pilinarafuture/storage/json_log.dart';

File? _path;
final diagnosticLog = JsonLog(
  () async => _path ??= File(
    p.join((await getApplicationDocumentsDirectory()).path, '.pili_logs.json'),
  ),
);

/// Separate from the in-memory performance recorder. The file remains in the
/// existing error-report format and is never part of a performance export.
final class LocalReportHandler extends ReportHandler {
  LocalReportHandler(this.log);
  final JsonLog log;

  @override
  Future<bool> handle(Report report) async {
    try {
      await log.append(report.toJson(enableCustomParameters: true));
      return true;
    } catch (_) {
      // The error handler must not recursively report a disk or encoding error.
      return false;
    }
  }
}
