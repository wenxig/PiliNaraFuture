import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/video/presentation/clip.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/video/play/url.dart';
import 'package:pilinarafuture/pages/video/controller.dart';

Future<void> exportVideoClip(
  BuildContext context,
  VideoDetailController video,
) async {
  final player = video.plPlayerController;
  final source = video.guardSource();
  bool current() => context.mounted && source();
  if (!current()) return;
  final streams = video.data.dash?.video;
  final duration = player.durationInMilliseconds / 1000;
  final cid = video.cid.peek();
  final options = <int, ClipStream>{};
  if (streams != null && duration > 0) {
    for (final id in streams.availableVideoQualities) {
      final preferred = video.findVideoByQa(id);
      final url = preferred.baseUrl;
      final address = url != null && url.isNotEmpty
          ? url
          : streams
                .where((v) => v.id == id && v.baseUrl?.isNotEmpty == true)
                .firstOrNull
                ?.baseUrl;
      if (address != null) {
        options[id] = (url: address, title: preferred.quality.shortDesc);
      }
    }
  }
  if (options.isEmpty) {
    SmartDialog.showToast(tr('player.clipUnavailable'));
    return;
  }
  final formats = {
    for (final item in video.selectableVideoFormats)
      ?item.quality: item.newDesc ?? item.quality.toString(),
  };
  final position = (player.positionInMilliseconds / 1000).clamp(0.0, duration);
  try {
    await video.clipExport.run<WebpClip>(
      current: current,
      pause: player.pauseTemporarily,
      resume: player.play,
      choose: () => chooseVideoClip(
        context,
        streams: options,
        formats: formats,
        position: position,
        duration: duration,
      ),
      export: (clip) =>
          saveVideoClip(context, clip, cid: cid, current: current),
    );
  } catch (_) {
    if (current()) {
      SmartDialog.showToast(
        tr('plugin.pl_player.view.view.showtoast_e7d81e90'),
      );
    }
  }
}
