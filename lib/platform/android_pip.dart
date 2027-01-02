import 'package:flutter/services.dart';

import 'package:pilinarafuture/utils/android/android_helper.dart';

/// Android PiP accepts aspect ratios in the inclusive range 1:2.39–2.39:1.
/// A partial or invalid pair must never become an invalid platform request.
(int, int) androidPipSize(int? width, int? height) {
  if (width == null || height == null || width <= 0 || height <= 0) {
    return (16, 9);
  }
  if (width * 100 > height * 239) return (16, 9);
  if (height * 100 > width * 239) return (9, 16);
  return (width, height);
}

void enterAndroidPip({
  int? width,
  int? height,
  bool autoEnter = false,
  required bool isLive,
  required bool isPlaying,
}) {
  final (w, h) = androidPipSize(width, height);
  PiliAndroidHelper.enterPip(
    w,
    h,
    autoEnter: autoEnter,
    isLive: isLive,
    isPlaying: isPlaying,
  );
}

/// One inbound channel for the app. A route change must never retain the
/// decoder which happened to be active at registration time.
void listenForAndroidPip(MethodChannel channel, void Function(bool)? changed) {
  channel.setMethodCallHandler(
    changed == null
        ? null
        : (call) async {
            if ((call.method, call.arguments) case (
              'onPipChanged',
              bool active,
            )) {
              changed(active);
            }
          },
  );
}
