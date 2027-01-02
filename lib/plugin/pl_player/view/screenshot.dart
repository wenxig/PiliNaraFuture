import 'package:flutter/widgets.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';

import 'package:pilinarafuture/design/png.dart';
import 'package:pilinarafuture/features/video/presentation/frame_preview.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';
import 'package:pilinarafuture/utils/image_utils.dart';

final _preview = FramePreview();

extension PlayerScreenshot on PlPlayerController {
  Future<void> takeScreenshot(BuildContext context) async {
    final source = videoPlayerController;
    if (source == null) {
      SmartDialog.showToast(
        tr('plugin.pl_player.controller.showtoast_aa647720'),
      );
      return;
    }
    final contentId = cid;
    final time = DurationUtils.formatDuration(positionInMilliseconds / 1000)
        .replaceAll(':', '-');
    return _preview.show(
      context,
      owner: this,
      current: () =>
          identical(source, videoPlayerController) && cid == contentId,
      capture: source.screenshot,
      notify: SmartDialog.showToast,
      save: (image) async {
        final bytes = await encodePng(image);
        if (bytes == null) throw StateError('PNG encoding returned no data');
        await ImageUtils.saveByteImg(
          bytes: bytes,
          fileName: 'screenshot_${contentId}_$time',
        );
      },
    );
  }
}
