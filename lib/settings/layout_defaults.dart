import 'package:flutter/foundation.dart' show PlatformDispatcher;
import 'package:flutter/gestures.dart' show kTouchSlop;

const defaultSuperChatWidth = 255.0;

double get deviceTouchSlop {
  final dispatcher = PlatformDispatcher.instance;
  final view = dispatcher.implicitView ?? dispatcher.views.firstOrNull;
  final physical = view?.gestureSettings.physicalTouchSlop;
  if (view == null || physical == null || view.devicePixelRatio <= 0) {
    return kTouchSlop;
  }
  return physical / view.devicePixelRatio;
}
