part of 'package:pilinarafuture/pages/live_room/controller.dart';

mixin _LiveSizeMixin on ViewModel, _LiveDataMixin {
  StreamSubscription<(int, int)>? _sizeSub;
  final streamAspectRatio = Signal<double?>(null);

  void _onSizeChanged((int, int) value) {
    if (!ownsPlayback || value.$1 <= 0 || value.$2 <= 0) return;
    streamAspectRatio.value = value.$1 / value.$2;
    final isVertical = value.$2 > value.$1;
    isPortrait.value = isVertical;
    plPlayerController.isVertical = isVertical;
  }

  void _startSizeSub() {
    if (!ownsPlayback) return;
    _stopSizeSub();
    final player = plPlayerController.videoPlayerController;
    if (player == null) return;
    _onSizeChanged((player.state.width, player.state.height));
    _sizeSub = player.stream.size.listen(
      _onSizeChanged,
    );
  }

  void _stopSizeSub() {
    _sizeSub?.cancel();
    _sizeSub = null;
  }

  @override
  void release() {
    _stopSizeSub();
    super.release();
  }
}
