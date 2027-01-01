import 'dart:ui' show VoidCallback;

import 'package:pilinarafuture/utils/link_opener.dart';

abstract final class PiliAndroidHelper {
  static const sdkInt = 0;
  static const isChromeOS = false;
  static const isPipAvailable = false;
  static const isPipMode = false;
  static String? get manufacturer => null;

  static void back() {}
  static void openLinkVerifySettings() {}
  static void updateDocProvider(bool enabled) {}
  static void updatePipActions(bool live, bool playing) {}
  static void setUserLeaveHint(VoidCallback? callback) {}
  static void watchScreenSize(VoidCallback callback) {}
  static (int, int)? maxScreenSize() => null;
  static bool openMusic(String title, String? artist, String? album) => false;
  static void enterPip(
    int width,
    int height, {
    required bool autoEnter,
    required bool isLive,
    required bool isPlaying,
  }) {}
  static void disableAutoEnterPip() {}
  static void createShortcut(
    String id,
    String uri,
    String label,
    String path,
  ) {}
  static void openUrl(String url, {String domain = '*.bilibili.com'}) =>
      LinkOpener.open(url);
  static void biliSendCommAntifraud(
    int action,
    int oid,
    int type,
    int rpId,
    int root,
    int parent,
    int ctime,
    String commentText,
    List<Object?> pictures,
    String sourceId,
    int uid,
    String cookie,
  ) {}
}
