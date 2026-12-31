import 'dart:io' show Process;

import 'package:pilinarafuture/domain/media_files.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:path/path.dart' as path;

late final String tmpDirPath;

late final String appSupportDirPath;

late String downloadPath;

String get defDownloadPath =>
    path.join(appSupportDirPath, MediaFiles.downloadDir);

abstract final class PathUtils {
  static String buildShadersAbsolutePath(
    String baseDirectory,
    List<String> shaders,
  ) {
    return shaders
        .map((shader) => path.join(baseDirectory, shader))
        .join(PlatformUtils.isWindows ? ';' : ':');
  }

  static Future<void> openDir(String dirPath) async {
    try {
      final String executable;
      if (PlatformUtils.isWindows) {
        executable = 'explorer';
      } else if (PlatformUtils.isMacOS) {
        executable = 'open';
      } else if (PlatformUtils.isLinux) {
        executable = 'xdg-open';
      } else {
        throw UnimplementedError();
      }
      await Process.run(executable, [dirPath]);
    } catch (e) {
      SmartDialog.showToast(e.toString());
    }
  }
}
