import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:pilinarafuture/services/logger.dart';
import 'package:catcher_2/model/report.dart';
import 'package:catcher_2/model/report_handler.dart';

class JsonFileHandler extends ReportHandler {
  final bool enableDeviceParameters;
  final bool enableApplicationParameters;
  final bool enableStackTrace;
  final bool enableCustomParameters;
  final bool printLogs;
  final bool handleWhenRejected;

  static final _file = LoggerUtils.getLogsPath().then(
    (file) => file.open(mode: FileMode.writeOnlyAppend),
  );
  static Future<void> _tail = Future.value();
  static const _maxLogBytes = 2 * 1024 * 1024;
  static const _maxEntryBytes = 128 * 1024;

  JsonFileHandler._({
    this.enableDeviceParameters = true,
    this.enableApplicationParameters = true,
    this.enableStackTrace = true,
    this.enableCustomParameters = true,
    this.printLogs = false,
    this.handleWhenRejected = false,
  });

  static Future<JsonFileHandler?> init({
    bool enableDeviceParameters = true,
    bool enableApplicationParameters = true,
    bool enableStackTrace = true,
    bool enableCustomParameters = true,
    bool printLogs = false,
    bool handleWhenRejected = false,
  }) async {
    try {
      await _file;
      return JsonFileHandler._(
        enableDeviceParameters: enableDeviceParameters,
        enableApplicationParameters: enableApplicationParameters,
        enableStackTrace: enableStackTrace,
        enableCustomParameters: enableCustomParameters,
        printLogs: printLogs,
        handleWhenRejected: handleWhenRejected,
      );
    } catch (e, s) {
      logger.e('Init log file', error: e, stackTrace: s);
      return null;
    }
  }

  static Future<RandomAccessFile> add(
    Future<RandomAccessFile> Function(RandomAccessFile) onValue,
  ) {
    final write = _tail
        .then((_) => _file)
        .then(onValue)
        .then((raf) => raf.flush());
    _tail = write.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return write;
  }

  static Future<void> record(Report report) async {
    try {
      await _write(report.toJson(enableCustomParameters: true));
    } on Exception {
      // Diagnostics should never interrupt the operation being reported.
    }
  }

  static Future<void> _write(Map<String, dynamic> report) async {
    var bytes = utf8.encode('${jsonEncode(report)}\n');
    if (bytes.length > _maxEntryBytes) {
      bytes = utf8.encode(
        '${jsonEncode({
          'error': '日志条目过大，内容已省略',
          'dateTime': report['dateTime'],
        })}\n',
      );
    }
    await add((raf) async {
      final length = await raf.length();
      if (length + bytes.length > _maxLogBytes) {
        final file = await LoggerUtils.getLogsPath();
        final reader = await file.open();
        late final List<int> tail;
        try {
          await reader.setPosition(math.max(0, length - _maxLogBytes ~/ 2));
          tail = await reader.read(_maxLogBytes ~/ 2);
        } finally {
          await reader.close();
        }
        final firstLineEnd = tail.indexOf(10);
        await raf.truncate(0);
        await raf.setPosition(0);
        if (firstLineEnd >= 0) {
          await raf.writeFrom(tail, firstLineEnd + 1);
        }
      } else {
        await raf.setPosition(length);
      }
      return raf.writeFrom(bytes);
    });
  }

  @override
  Future<bool> handle(Report report) async {
    try {
      await _processReport(report);
      return true;
    } catch (exc) {
      stderr.writeln('Write log failed: ${exc.runtimeType}');
      return false;
    }
  }

  Future<void> _processReport(Report report) {
    if (printLogs) {
      logger.d('Writing report to file');
    }
    final json = report.toJson(
      enableDeviceParameters: enableDeviceParameters,
      enableApplicationParameters: enableApplicationParameters,
      enableStackTrace: enableStackTrace,
      enableCustomParameters: enableCustomParameters,
    );
    return _write(json);
  }
}
