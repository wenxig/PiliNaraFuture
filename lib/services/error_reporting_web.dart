import 'dart:async';

import 'package:catcher_2/model/report.dart';
import 'package:catcher_2/model/report_handler.dart';
import 'package:flutter/widgets.dart';

import 'dart:ui' show PlatformDispatcher;

import 'package:logger/logger.dart';

export 'package:catcher_2/model/report.dart';

class ConsoleHandler extends ReportHandler {
  const ConsoleHandler();
  @override
  Future<bool> handle(Report report) async {
    debugPrint(report.toString());
    return true;
  }
}

class Catcher2 {
  Catcher2(
    this.handlers,
    Widget root, {
    Logger? logger,
    required this.customParameters,
  }) {
    instance = this;
    FlutterError.onError = (details) {
      FlutterError.presentError(details);
      reportCheckedError(details.exception, details.stack);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      reportCheckedError(error, stack);
      return true;
    };
    runApp(root);
  }
  static Catcher2? instance;
  final List<ReportHandler> handlers;
  final Map<String, dynamic> customParameters;
  final deviceParameters = <String, dynamic>{};
  final applicationParameters = <String, dynamic>{'platform': 'Web'};

  static void reportCheckedError(Object error, StackTrace? stack) {
    final catcher = instance;
    if (catcher == null) return;
    final report = Report(
      error,
      stack,
      DateTime.now(),
      catcher.deviceParameters,
      catcher.applicationParameters,
      catcher.customParameters,
      null,
    );
    for (final handler in catcher.handlers) {
      unawaited(handler.handle(report));
    }
  }
}
