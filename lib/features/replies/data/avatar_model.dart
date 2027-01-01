import 'dart:io';

import 'package:anti_deepseek/version.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import 'package:pilinarafuture/utils/path_utils.dart';

typedef ModelFetch = Future<void> Function(
  File target,
  CancelToken token,
  void Function(int bytes) progress,
);

enum ModelPhase { download, verify, install, cancel, remove }

typedef ModelProgress = ({ModelPhase phase, int percent});

final class ReplyAvatarModel {
  ReplyAvatarModel({
    this._location,
    this._fetch = _download,
    this.beforeRemove,
  });

  static const version = antiDeepSeekVersion;
  // Reuse existing downloads while the encoder digest is unchanged.
  static const _encoderCacheVersion = 'v1.0.0';
  static const size = 89117001;
  static const digest =
      '583fd1110a514667812fee7d684952aaf82a99b959760c8d7dca7e0ab9839299';
  final File? _location;
  final ModelFetch _fetch;
  final Future<void> Function()? beforeRemove;
  final progress = ValueNotifier<ModelProgress?>(null);
  late final file =
      _location ??
      File(
        '$appSupportDirPath/anti-deepseek/$_encoderCacheVersion/image-clip-encoder.onnx',
      );
  late final installed = ValueNotifier(_exists());
  CancelToken? _active;
  bool _disposed = false;

  bool _exists() {
    if (kIsWeb) return false;
    try {
      return file.lengthSync() == size;
    } on FileSystemException {
      return false;
    }
  }

  static Future<void> _download(
    File target,
    CancelToken token,
    void Function(int) report,
  ) async {
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 60),
      ),
    );
    try {
      await dio.download(
        'https://github.com/wenxig/anti-deepseek/releases/download/$version/image-clip-encoder.onnx',
        target.path,
        cancelToken: token,
        onReceiveProgress: (n, _) => report(n),
      );
    } finally {
      dio.close(force: true);
    }
  }

  static Future<bool> _verify(String path) async {
    final file = File(path);
    return await file.length() == size &&
        (await sha256.bind(file.openRead()).first).toString() == digest;
  }

  void cancel() {
    final token = _active;
    if (token == null || token.isCancelled) return;
    token.cancel();
    if (!_disposed) progress.value = (phase: ModelPhase.cancel, percent: 0);
  }

  Future<void> download() async {
    if (_disposed || progress.value != null || installed.value || kIsWeb) {
      return;
    }
    final token = _active = CancelToken();
    final partial = File('${file.path}.part');
    progress.value = (phase: ModelPhase.download, percent: 0);
    try {
      await partial.parent.create(recursive: true);
      if (token.isCancelled) return;
      await _fetch(partial, token, (n) {
        if (!token.isCancelled &&
            identical(_active, token) &&
            progress.value?.phase == ModelPhase.download) {
          progress.value = (
            phase: ModelPhase.download,
            percent: (n * 100 / size).round().clamp(0, 100),
          );
        }
      });
      if (token.isCancelled) return;
      progress.value = (phase: ModelPhase.verify, percent: 100);
      final verified = await compute(_verify, partial.path);
      if (token.isCancelled) return;
      if (!verified) throw const FormatException('头像模型校验失败，请重新下载');
      // Stop accepting cancellation before the atomic rename.
      _active = null;
      progress.value = (phase: ModelPhase.install, percent: 100);
      await partial.rename(file.path);
      if (!_disposed) installed.value = true;
    } on DioException {
      if (!token.isCancelled) rethrow;
    } finally {
      _active = null;
      try {
        await _delete(partial);
      } finally {
        if (!_disposed) progress.value = null;
      }
    }
  }

  static Future<void> _delete(File target) async {
    try {
      await target.delete();
    } on PathNotFoundException {
      // A completed rename or a cancelled transport may already own cleanup.
    }
  }

  Future<void> remove() async {
    if (_disposed || progress.value != null || !installed.value) return;
    progress.value = (phase: ModelPhase.remove, percent: 0);
    installed.value = false;
    try {
      await beforeRemove?.call();
      await _delete(file);
    } finally {
      if (!_disposed) {
        installed.value = _exists();
        progress.value = null;
      }
    }
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    cancel();
    progress.dispose();
    installed.dispose();
  }
}
