import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import 'package:pilinarafuture/plugin/pl_player/platform/player_web.dart';

class VideoControllerConfiguration {
  const VideoControllerConfiguration({
    bool? enableHardwareAcceleration,
    bool? androidAttachSurfaceAfterVideoParameters,
    String? hwdec,
  });
}

class VideoController {
  VideoController._(this.player) {
    void resize((int, int) size) {
      rect.value = size.$1 > 0 && size.$2 > 0
          ? Rect.fromLTWH(0, 0, size.$1.toDouble(), size.$2.toDouble())
          : null;
    }

    resize((player.state.width, player.state.height));
    final subscription = player.stream.size.listen(resize);
    player.release.add(() async {
      await subscription.cancel();
      rect.dispose();
      id.dispose();
    });
  }
  final Player player;
  Future<void> get waitUntilFirstFrameRendered => player.firstFrame;
  final rect = ValueNotifier<Rect?>(null);
  final id = ValueNotifier<int?>(null);
  static Future<VideoController> create(
    Player player, {
    VideoControllerConfiguration? configuration,
  }) async => VideoController._(player);
}

class SimpleVideo extends StatelessWidget {
  const SimpleVideo({
    super.key,
    required this.controller,
    this.fill = Colors.black,
    this.aspectRatio,
  });
  final VideoController controller;
  final Color fill;
  final double? aspectRatio;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: controller.rect,
    builder: (_, rect, child) {
      final height = rect == null || rect.height == 0 ? 180.0 : rect.height;
      return SizedBox(
        width: height * (aspectRatio ?? rect?.size.aspectRatio ?? 16 / 9),
        height: height,
        child: ColoredBox(color: fill, child: child),
      );
    },
    child: HtmlElementView.fromTagName(
      key: ObjectKey(controller),
      tagName: 'div',
      onElementCreated: (element) {
        (element as web.HTMLDivElement)
          ..style.pointerEvents = 'none'
          ..appendChild(controller.player.video);
      },
    ),
  );
}
