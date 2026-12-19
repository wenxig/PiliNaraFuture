import 'package:pilinarafuture/i18n/strings.dart';

import 'dart:typed_data' show Uint8List;

import 'package:file_picker/file_picker.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

abstract final class StorageUtils {
  static Future<bool> saveBytes2File({
    required String name,
    required Uint8List bytes,
  }) async {
    try {
      final path = await FilePicker.saveFile(fileName: name, bytes: bytes);
      if (path == null) {
        SmartDialog.showToast(tr('utils.storage_utils.showtoast_fa316ddb'));
        return false;
      }
      SmartDialog.showToast(tr('utils.storage_utils.showtoast_1bd91a7d'));
      return true;
    } catch (e) {
      SmartDialog.showToast(tr('utils.storage_utils.showtoast_54ae50e5', [e]));
      return false;
    }
  }
}
