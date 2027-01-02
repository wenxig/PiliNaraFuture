import 'package:flutter/services.dart' show HapticFeedback;

import 'package:pilinarafuture/settings/settings.dart';

bool enableFeedback = prefs.read(K.feedBackEnable);
void feedBack() {
  if (enableFeedback) {
    HapticFeedback.lightImpact();
  }
}
