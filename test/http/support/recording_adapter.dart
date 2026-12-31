import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';

final class RecordingAdapter implements HttpClientAdapter {
  RecordingAdapter(this.reply);
  final ResponseBody Function(RequestOptions) reply;
  final requests = <RequestOptions>[];
  final first = Completer<void>();

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    if (!first.isCompleted) first.complete();
    return reply(options);
  }

  @override
  void close({bool force = false}) {}
}
