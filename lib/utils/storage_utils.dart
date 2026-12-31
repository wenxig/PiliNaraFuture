import 'dart:typed_data' show Uint8List;

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/file_export.dart';

abstract final class StorageUtils {
  static Future<bool> saveBytes2File({
    required String name,
    required Uint8List bytes,
  }) async {
    try {
      if (!await fileExports.bytes(name, bytes)) {
        SmartDialog.showToast(tr('utils.storage_utils.showtoast_fa316ddb'));
        return false;
      }
      SmartDialog.showToast(tr('utils.storage_utils.showtoast_1bd91a7d'));
      return true;
    } catch (_) {
      SmartDialog.showToast(tr('people.saveFailed'));
      return false;
    }
  }
}
