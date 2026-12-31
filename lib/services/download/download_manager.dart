import 'dart:io';

import 'package:dio/dio.dart';
import 'package:pilinarafuture/features/downloads/data/range_transfer.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/utils/extension/string_ext.dart';

final class DownloadManager {
  DownloadManager({
    required Dio client,
    required String url,
    required String path,
    required void Function(int, int)? onReceiveProgress,
    required void Function([Object? error]) onDone,
  }) {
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
      cancellation: _cancelToken,
      onProgress: onReceiveProgress,
    );
    task = _start(transfer, onDone);
  }

  DownloadStatus _status = DownloadStatus.downloading;
  DownloadStatus get status => _status;
  final _cancelToken = CancelToken();
  late final Future<void> task;

  Future<void> _start(
    RangeTransfer transfer,
    void Function([Object? error]) onDone,
  ) async {
    final issue = await appPerformance.measure(
      Operation.downloadTransfer,
      () async {
        try {
          await transfer.run();
          if (_cancelToken.cancelError case final error?) throw error;
          _status = DownloadStatus.completed;
          return null;
        } catch (error) {
          if (_status == DownloadStatus.downloading) {
            _status = DownloadStatus.failDownload;
          }
          return error;
        }
      },
      classify: (error) => error == null
          ? Outcome.success
          : _cancelToken.isCancelled
          ? Outcome.cancelled
          : Outcome.failed,
    );
    onDone(issue);
  }

  Future<void> cancel({required bool isDelete}) {
    if (!isDelete && _status == DownloadStatus.downloading) {
      _status = DownloadStatus.pause;
    }
    if (!_cancelToken.isCancelled) _cancelToken.cancel();
    return task;
  }
}
