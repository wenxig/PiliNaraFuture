import 'package:pilinarafuture/platform/environment.dart';
import 'package:flutter/foundation.dart' show debugPrint, kDebugMode;
import 'package:webview_all_linux/webview_all_linux.dart';

abstract final class LinuxCookieManager {
  static LinuxWebViewCookieManager get manager => LinuxWebViewCookieManager(
    const LinuxWebViewCookieManagerCreationParams(),
  );

  static Future<void> deleteAllCookies() async {
    if (!PlatformUtils.isLinux) return;
    try {
      await manager.clearCookies();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('LinuxCookieManager: deleteAllCookies failed: $e');
      }
    }
  }

  /// Matches the original Linux cache action, which cleared all website data.
  static Future<void> clearAllWebsiteData() async {
    final result = await LinuxWebViewDataManager(
      const LinuxWebViewDataManagerCreationParams(),
    ).clearAllWebsiteData();
    if (!result.isComplete) {
      final errors = result.failures.values.toSet().join('; ');
      throw StateError(errors.isEmpty ? '未能清理全部网站数据' : errors);
    }
  }
}
