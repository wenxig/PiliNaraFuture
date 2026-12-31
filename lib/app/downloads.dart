import 'dart:io';

import 'package:get/get.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:pilinarafuture/domain/media_files.dart';
import 'package:pilinarafuture/services/download/download_folder_service.dart';
import 'package:pilinarafuture/services/download/download_library_service.dart';
import 'package:pilinarafuture/services/download/download_service.dart';
import 'package:pilinarafuture/services/logger.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/storage_pref.dart';

Future<String> resolveDownloadDirectory() async {
  if (PlatformUtils.isDesktop) {
    final custom = Pref.downloadPath;
    if (custom != null && custom.isNotEmpty) {
      try {
        return (await Directory(custom).create(recursive: true)).path;
      } on FileSystemException {
        // A removable disk might return next time. Keep the saved choice.
        return defDownloadPath;
      }
    }
  } else if (PlatformUtils.isAndroid) {
    final external = await getExternalStorageDirectory();
    if (external != null) {
      return path.join(external.path, MediaFiles.downloadDir);
    }
  }
  return defDownloadPath;
}

DownloadService installDownloads(String root) {
  final downloads = Get.put(
    DownloadService(
      directory: root,
      cachePlayInfo: Pref.cachePlayInfo,
      saveDirectory: (root) => path.equals(root, defDownloadPath)
          ? prefs.remove(K.downloadPath)
          : prefs.write(K.downloadPath.to(root)),
      onReadFailure: (type) => LoggerUtils.recordDiagnostic(
        '离线缓存目录读取失败',
        {'errorType': type.toString()},
        enabled: Pref.enableLog,
      ).ignore(),
    ),
  );
  final folders = Get.put(DownloadFolderService(downloads));
  Get.put(DownloadLibraryService(downloads, folders));
  return downloads;
}
