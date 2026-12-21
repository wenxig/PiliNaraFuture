import 'dart:convert';
import 'dart:ui';

import 'package:pilinarafuture/utils/platform_utils.dart';
import 'package:pilinarafuture/utils/android/bindings.g.dart';
import 'package:pilinarafuture/utils/device_utils.dart';
import 'package:pilinarafuture/utils/page_utils.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:jni/jni.dart';

abstract final class PiliAndroidHelper {
  static bool get isPipMode => AndroidHelper.isPipMode;
  static int get sdkInt => AndroidHelper.sdkInt();
  static bool get isChromeOS => AndroidHelper.isChromeOS;
  static void back() => AndroidHelper.back();
  static void openLinkVerifySettings() =>
      AndroidHelper.openLinkVerifySettings();
  static void updateDocProvider(bool enabled) =>
      AndroidHelper.updateDocProvider(enabled);
  static String? get manufacturer =>
      AndroidHelper.manufacturer()?.toDartString(releaseOriginal: true);
  static void updatePipActions(bool live, bool playing) =>
      AndroidHelper.updatePipActions(
        PlatformDispatcher.instance.engineId!,
        live,
        playing,
      );

  static void setUserLeaveHint(VoidCallback? callback) {
    final runnable = callback == null
        ? null
        : Runnable.implement($Runnable(run: callback));
    AndroidHelper$ToDart.onUserLeaveHint = runnable;
    runnable?.release();
  }

  static void watchScreenSize(VoidCallback callback) {
    if (!AndroidHelper.isFoldable) return;
    final runnable = Runnable.implement($Runnable(run: callback));
    AndroidHelper$ToDart.onConfigurationChanged = runnable;
    runnable.release();
  }

  static final isPipAvailable = AndroidHelper.isPipAvailable;

  static void biliSendCommAntifraud(
    int action,
    int oid,
    int type,
    int rpId,
    int root,
    int parent,
    int ctime,
    String commentText,
    List pictures,
    String sourceId,
    int uid,
    String cookie,
  ) {
    final jCommentText = commentText.toJString();
    final jSourceId = sourceId.toJString();
    final jCookie = cookie.toJString();
    final jPictures = pictures.isEmpty
        ? null
        : jsonEncode(pictures).toJString();

    try {
      AndroidHelper.biliSendCommAntifraud(
        action,
        oid,
        type,
        rpId,
        root,
        parent,
        ctime,
        jCommentText,
        jPictures,
        jSourceId,
        uid,
        jCookie,
      );
    } finally {
      jCommentText.release();
      jSourceId.release();
      jCookie.release();
      jPictures?.release();
    }
  }

  static bool openMusic(String title, String? artist, String? album) {
    final jTitle = title.toJString();
    final jArtist = artist?.toJString();
    final jAlbum = album?.toJString();
    try {
      return AndroidHelper.openMusic(jTitle, jArtist, jAlbum);
    } finally {
      jTitle.release();
      jArtist?.release();
      jAlbum?.release();
    }
  }

  @pragma('vm:prefer-inline')
  static void enterPip(
    int width,
    int height, {
    required bool autoEnter,
    required bool isLive,
    required bool isPlaying,
  }) => AndroidHelper.enterPip(
    PlatformDispatcher.instance.engineId!,
    width,
    height,
    autoEnter,
    isLive,
    isPlaying,
  );

  @pragma('vm:prefer-inline')
  static void disableAutoEnterPip() =>
      AndroidHelper.disableAutoEnterPip(PlatformDispatcher.instance.engineId!);

  static (int, int)? maxScreenSize() {
    final jIArr = AndroidHelper.maxScreenSize();
    if (jIArr != null) {
      try {
        return (jIArr[0], jIArr[1]);
      } finally {
        jIArr.release();
      }
    }
    return null;
  }

  static void createShortcut(String id, String uri, String label, String path) {
    final jId = id.toJString();
    final jUri = uri.toJString();
    final jLabel = label.toJString();
    final jPath = path.toJString();
    try {
      AndroidHelper.createShortcut(jId, jUri, jLabel, jPath);
    } finally {
      jId.release();
      jUri.release();
      jLabel.release();
      jPath.release();
    }
  }

  static void openUrl(String url, {String domain = '*.bilibili.com'}) {
    if (!PlatformUtils.isAndroid || DeviceUtils.sdkInt < 31) {
      PageUtils.launchURL(url);
      return;
    }
    final jDomain = domain.toJString();
    JString? jUrl;
    try {
      if (AndroidHelper.isDomainVerified(jDomain)) {
        jUrl = url.toJString();
        final jStr = AndroidHelper.openUrl(jUrl);
        if (jStr != null) {
          SmartDialog.showToast(jStr.toDartString(releaseOriginal: true));
        }
      } else {
        PageUtils.launchURL(url);
      }
    } finally {
      jDomain.release();
      jUrl?.release();
    }
  }
}
