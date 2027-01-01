import 'dart:convert';

import 'package:catcher_2/utils/log_printer.dart';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';

import 'package:pilinarafuture/features/diagnostics/data/logs.dart';
import 'package:pilinarafuture/services/error_reporting.dart';
import 'package:pilinarafuture/settings/settings.dart';

final logger = PiliLogger();

class PiliLogger extends Logger {
  PiliLogger()
    : super(
        filter: ProductionFilter(),
        printer: PrettyLogPrinter(
          dateTimeFormat: PrettyLogPrinter.toEncodableFallback,
        ),
        level: .trace,
      );

  @override
  void log(
    Level level,
    Object? message, {
    Object? error,
    StackTrace? stackTrace,
    DateTime? time,
  }) {
    // 如果日志开关关闭，且不是调试模式，则直接返回，不处理任何逻辑（节省性能）
    if (!prefs.read(K.enableLog) && !kDebugMode) {
      return;
    }

    if (prefs.read(K.enableLog) &&
        (level == Level.error || level == Level.fatal)) {
      try {
        Catcher2.reportCheckedError(
          error ?? message ?? 'Unknown error',
          stackTrace,
        );
      } catch (e) {
        // Fallback if Catcher2 is not initialized or fails
      }
    }

    // 只有在调试模式或者开启了日志时，才交给父类处理（打印到控制台等）
    super.log(level, message, error: error, stackTrace: stackTrace, time: time);
  }
}

abstract final class LoggerUtils {
  static Future<void> recordDiagnostic(
    String event,
    Map<String, Object?> details, {
    bool enabled = true,
  }) async {
    if (!enabled || kIsWeb) return;
    await LocalReportHandler(diagnosticLog).handle(
      Report(event, null, DateTime.now(), const {}, const {}, details, null),
    );
  }

  static Future<List<Report>> readLogs() async {
    if (kIsWeb) return const [];
    try {
      final lines = await diagnosticLog.read();
      return [
        for (final line in lines.reversed)
          if (line.isNotEmpty) _decode(line),
      ];
    } catch (error) {
      return [_unreadable(error)];
    }
  }

  static Report _decode(String line) {
    try {
      return Report.fromJson(jsonDecode(line) as Map<String, dynamic>);
    } catch (error) {
      return _unreadable(error);
    }
  }

  static Report _unreadable(Object error) => Report(
    'Parse log failed: ${error.runtimeType}',
    null,
    DateTime.now(),
    const {},
    const {},
    const {},
    null,
  );

  static Future<bool> clearLogs() async {
    try {
      if (!kIsWeb) await diagnosticLog.clear();
      return true;
    } catch (_) {
      return false;
    }
  }
}
