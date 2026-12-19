import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:url_launcher/url_launcher.dart';

/// 外部链接入口 —— 0.1.0.1-beta 起移除「兼容模式 / 链接卡片」整套绕路逻辑。
///
/// 直接调用系统浏览器；失败就把链接复制到剪贴板。保持 open() 签名不变，
/// page_utils / web_login_view 的调用点无需改动。
abstract final class LinkOpener {
  static String normalize(String url) {
    final u = url.trim();
    if (u.startsWith('//')) return 'https:$u';
    if (Uri.tryParse(u)?.hasScheme == false) {
      return 'https://$u';
    }
    return u;
  }

  static Future<void> open(
    String url, {
    LaunchMode mode = LaunchMode.externalApplication,
  }) async {
    final link = normalize(url);
    final uri = Uri.tryParse(link);
    if (uri == null) {
      SmartDialog.showToast(tr('utils.link_opener.showtoast_ae6a2a60', [url]));
      return;
    }
    try {
      if (await launchUrl(uri, mode: mode)) return;
    } catch (_) {}
    try {
      await Utils.copyText(link);
      SmartDialog.showToast(tr('utils.link_opener.showtoast_b02024c0'));
    } catch (_) {}
  }
}
