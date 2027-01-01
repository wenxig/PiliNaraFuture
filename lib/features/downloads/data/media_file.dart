import 'dart:io';

import 'package:dio/dio.dart';

import 'package:pilinarafuture/features/downloads/data/range_transfer.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';

Future<Outcome> downloadMediaFile({
  required Dio client,
  required String url,
  required String path,
  required CancelToken cancellation,
  void Function(int, int)? onReceiveProgress,
}) => appPerformance.measure(Operation.downloadTransfer, () async {
  final transfer = RangeTransfer(
    target: File(path),
    read: (offset, token) async {
      final response = await client.get<ResponseBody>(
        url.http2https,
        options: Options(
          headers: {'range': 'bytes=$offset-', 'accept-encoding': 'identity'},
          responseType: ResponseType.stream,
          validateStatus: (status) =>
              status == 200 || status == 206 || status == 416,
        ),
        cancelToken: token,
      );
      return response.data!;
    },
    cancellation: cancellation,
    onProgress: onReceiveProgress,
  );
  try {
    await transfer.run();
    return cancellation.isCancelled ? Outcome.cancelled : Outcome.success;
  } catch (_) {
    return cancellation.isCancelled ? Outcome.cancelled : Outcome.failed;
  }
}, classify: (outcome) => outcome);
