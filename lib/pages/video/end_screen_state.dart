import 'dart:async';

import 'package:get/get.dart';
import 'package:pilinarafuture/plugin/pl_player/models/play_repeat.dart';

// 只消费本次播放的完成事件，切换全屏不会重新消费。
class EndScreenState {
  final visible = false.obs;
  bool _completed = false;
  StreamSubscription<bool>? _fullscreen;

  void complete({
    required RxBool fullscreen,
    required PlayRepeat repeat,
    required bool stayedPaused,
  }) {
    if (_completed) return;
    _completed = true;
    if (!fullscreen.value ||
        !stayedPaused ||
        (repeat != PlayRepeat.pause && repeat != PlayRepeat.listOrder)) {
      return;
    }
    _fullscreen = fullscreen.listen((active) {
      if (!active) dismiss();
    });
    visible.value = true;
  }

  void dismiss() {
    _fullscreen?.cancel();
    _fullscreen = null;
    visible.value = false;
  }

  void reset() {
    _completed = false;
    dismiss();
  }
}
