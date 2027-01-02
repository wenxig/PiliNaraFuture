import 'dart:io';

import 'package:dio/dio.dart';

/// Parse only one complete header. Compare server timestamps on the server
/// clock when possible, since the user's local clock may differ.
extension RetryTiming on Headers {
  static final _seconds = RegExp(r'^[0-9]{1,9}$');

  DateTime? _date(String? value) {
    if (value == null) return null;
    try {
      return HttpDate.parse(value);
    } on HttpException {
      return null;
    }
  }

  DateTime get responseTime =>
      _date(this[HttpHeaders.dateHeader]?.singleOrNull) ?? DateTime.now();

  Duration? get retryAfter {
    final raw = this[HttpHeaders.retryAfterHeader]?.singleOrNull;
    if (raw == null) return null;
    if (_seconds.hasMatch(raw)) {
      return Duration(seconds: int.parse(raw));
    }
    final delay = _date(raw)?.difference(responseTime);
    return delay != null && !delay.isNegative ? delay : null;
  }
}
