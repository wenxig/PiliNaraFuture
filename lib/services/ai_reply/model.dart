import 'dart:io';

import 'package:anti_deepseek/version.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:pilinarafuture/utils/path_utils.dart';

class ReplyAvatarModel {
  static const version = antiDeepSeekVersion;
  // Reuse existing downloads while the encoder digest is unchanged.
  static const _encoderCacheVersion = 'v1.0.0';
  static const size = 89117001;
  static const digest =
      '583fd1110a514667812fee7d684952aaf82a99b959760c8d7dca7e0ab9839299';
  final progress = ValueNotifier<double?>(null);
  File get file => File(
    '$appSupportDirPath/anti-deepseek/$_encoderCacheVersion/image-clip-encoder.onnx',
  );
  late final installed = ValueNotifier(
    !kIsWeb && file.existsSync() && file.lengthSync() == size,
  );

  Future<void> download() async {
    if (progress.value != null || installed.value) return;
    progress.value = 0;
    final partial = File('${file.path}.part');
    final dio = Dio(
      BaseOptions(
        connectTimeout: const Duration(seconds: 20),
        receiveTimeout: const Duration(seconds: 60),
      ),
    );
    try {
      await partial.parent.create(recursive: true);
      await dio.download(
        'https://github.com/wenxig/anti-deepseek/releases/download/$version/image-clip-encoder.onnx',
        partial.path,
        onReceiveProgress: (n, _) => progress.value = (n / size).clamp(0, 1),
      );
      if (await partial.length() != size ||
          (await sha256.bind(partial.openRead()).first).toString() != digest) {
        throw const FormatException('头像模型校验失败，请重新下载');
      }
      await partial.rename(file.path);
      installed.value = true;
    } finally {
      dio.close(force: true);
      try {
        if (partial.existsSync()) await partial.delete();
      } finally {
        progress.value = null;
      }
    }
  }

  Future<void> remove() async {
    if (progress.value != null) return;
    await file.delete();
    installed.value = false;
  }
}
