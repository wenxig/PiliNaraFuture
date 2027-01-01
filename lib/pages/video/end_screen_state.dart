import 'package:pilinarafuture/models/common/video/play_repeat.dart';
import 'package:pilinarafuture/state/signals.dart';

// 只消费本次播放的完成事件，切换全屏不会重新消费。
class EndScreenState {
  final visible = signal(false);
  bool _completed = false;
  EffectCleanup? _fullscreen;

  void complete({
    required ReadonlySignal<bool> fullscreen,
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
    _fullscreen = fullscreen.listenChanges((active) {
      if (!active) dismiss();
    });
    visible.value = true;
  }

  void dismiss() {
    _fullscreen?.call();
    _fullscreen = null;
    visible.value = false;
  }

  void reset() {
    _completed = false;
    dismiss();
  }
}
