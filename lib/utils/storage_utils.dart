import 'dart:typed_data' show Uint8List;

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/file_export.dart';

abstract final class StorageUtils {
  /// True only when the picker confirms a save. Browser dispatch alone
  /// never permits destructive follow-ups such as clearing AI feedback.
  static Future<bool> saveBytes2File({
    required String name,
    required Uint8List bytes,
    String mimeType = 'application/octet-stream',
  }) async {
    try {
      final result = await fileExports.deliver(name, bytes, mimeType: mimeType);
      SmartDialog.showToast(switch (result) {
        FileDelivery.browser => tr('files.browser'),
        FileDelivery.canceled => tr('utils.storage_utils.showtoast_fa316ddb'),
        FileDelivery.saved => tr('utils.storage_utils.showtoast_1bd91a7d'),
      });
      return result == FileDelivery.saved;
    } catch (_) {
      SmartDialog.showToast(tr('people.saveFailed'));
      return false;
    }
  }
}
