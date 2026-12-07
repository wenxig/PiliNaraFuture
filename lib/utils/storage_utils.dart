import 'dart:typed_data' show Uint8List;

import 'package:file_picker/file_picker.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

abstract final class StorageUtils {
  static Future<bool> saveBytes2File({
    required String name,
    required Uint8List bytes,
  }) async {
    try {
      final path = await FilePicker.saveFile(
        fileName: name,
        bytes: bytes,
      );
      if (path == null) {
        SmartDialog.showToast("取消保存");
        return false;
      }
      SmartDialog.showToast("已保存");
      return true;
    } catch (e) {
      SmartDialog.showToast("保存失败: $e");
      return false;
    }
  }
}
