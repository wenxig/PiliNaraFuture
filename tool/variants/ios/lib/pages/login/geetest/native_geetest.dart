import 'dart:async';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:gt3_flutter_plugin/gt3_flutter_plugin.dart';

Future<Map<String, dynamic>?> Function(String, String)? get nativeGeetest =>
    _verify;

Future<Map<String, dynamic>?> _verify(String gt, String challenge) {
  final result = Completer<Map<String, dynamic>?>();
  void finish([Map<String, dynamic>? data]) {
    if (!result.isCompleted) result.complete(data);
  }

  Gt3FlutterPlugin()
    ..addEventHandler(
      onShow: (_) {},
      onClose: (_) {
        SmartDialog.showToast('关闭验证');
        finish();
      },
      onResult: (message) {
        finish(
          message['code'] == '1'
              ? Map<String, dynamic>.from(message['result'])
              : null,
        );
      },
      onError: (message) {
        SmartDialog.showToast('Captcha onError: $message');
        finish();
      },
    )
    ..startCaptcha(
      Gt3RegisterData(gt: gt, challenge: challenge, success: true),
    );
  return result.future;
}
