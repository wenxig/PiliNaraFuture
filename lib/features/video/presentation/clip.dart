import 'dart:io';

import 'package:collection/collection.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as path;

import 'package:pilinarafuture/common/widgets/loading_widget.dart';
import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/design/time_range_editor.dart';
import 'package:pilinarafuture/design/value_menu.dart';
import 'package:pilinarafuture/domain/media_range.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/mpv_convert_webp.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/file_ext.dart';
import 'package:pilinarafuture/utils/image_utils.dart';
import 'package:pilinarafuture/utils/path_utils.dart';

typedef ClipStream = ({String url, String title});
typedef WebpClip = ({String url, MediaRange range, WebpPreset preset});

Future<WebpClip?> chooseVideoClip(
  BuildContext context, {
  required Map<int, ClipStream> streams,
  required Map<int, String> formats,
  required double position,
  required double duration,
}) {
  final visible = streams.keys.where(formats.containsKey);
  var quality = (visible.isEmpty ? streams.keys : visible).min;
  var preset = WebpPreset.def;
  MediaRange range = (start: position, end: position);
  return showAppDialog<WebpClip>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, update) {
        final theme = Theme.of(context);
        final ready = (range.start * 1000).round() < (range.end * 1000).round();
        return AlertDialog(
          scrollable: true,
          title: Text(tr('plugin.pl_player.view.view.text_f0e8757d')),
          content: Column(
            spacing: 12,
            mainAxisSize: MainAxisSize.min,
            children: [
              TimeRangeEditor(
                value: range,
                onChanged: (value) => update(() => range = value),
                currentPosition: () => position,
                duration: duration,
              ),
              ValueMenu<int>(
                title: tr('plugin.pl_player.view.view.popupmenutext_ee019d75'),
                value: quality,
                onSelected: (value) => update(() => quality = value),
                itemBuilder: (_) => [
                  for (final entry in formats.entries)
                    PopupMenuItem(
                      enabled: streams.containsKey(entry.key),
                      value: entry.key,
                      child: Text(entry.value),
                    ),
                  if (!formats.containsKey(quality))
                    PopupMenuItem(
                      value: quality,
                      child: Text(streams[quality]!.title),
                    ),
                ],
                getSelectTitle: (value) => streams[value]!.title,
              ),
              ValueMenu<WebpPreset>(
                title: tr('plugin.pl_player.view.view.popupmenutext_ca8aa903'),
                value: preset,
                onSelected: (value) => update(() => preset = value),
                itemBuilder: (_) => [
                  for (final option in WebpPreset.values)
                    PopupMenuItem(value: option, child: Text(option.name)),
                ],
                getSelectTitle: (value) => '${value.name}(${value.desc})',
              ),
              Text(
                tr('plugin.pl_player.view.view.text_b0cf21c5'),
                style: theme.textTheme.bodySmall,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => dismissRoute(context),
              child: Text(
                tr('plugin.pl_player.view.view.text_2cd0f3be'),
                style: TextStyle(color: theme.colorScheme.outline),
              ),
            ),
            TextButton(
              onPressed: ready
                  ? () => finishRoute<WebpClip>(context, (
                      url: streams[quality]!.url,
                      range: range,
                      preset: preset,
                    ))
                  : null,
              child: Text(tr('plugin.pl_player.view.view.text_fac2a67a')),
            ),
          ],
        );
      },
    ),
  );
}

Future<void> saveVideoClip(
  BuildContext context,
  WebpClip clip, {
  required int cid,
  required bool Function() current,
}) async {
  final folder = await Directory(tmpDirPath).createTemp('webp-');
  try {
    if (!context.mounted || !current()) return;
    final (:start, :end) = clip.range;
    final name =
        '$cid-${start.toStringAsFixed(3)}_${end.toStringAsFixed(3)}.webp';
    final file = path.join(folder.path, name);
    final progress = signal(0.0);
    final encoder = MpvConvertWebp(
      clip.url,
      file,
      start,
      end,
      preset: clip.preset,
      progress: progress,
    );
    final result = await showClipProgress(
      context,
      progress: progress,
      convert: encoder.convert,
      cancel: encoder.dispose,
    );
    if (!current() || result == Outcome.cancelled) return;
    if (result != Outcome.success) throw StateError('WebP conversion failed');
    await ImageUtils.saveFileImg(filePath: file, fileName: name);
  } finally {
    await folder.tryDel(recursive: true);
  }
}

/// If another dialog covers the encoder, only remove this exact route.
/// Wait for native shutdown before the caller cleans up the temporary file.
Future<Outcome> showClipProgress(
  BuildContext context, {
  required Signal<double> progress,
  required Future<bool> Function() convert,
  required VoidCallback cancel,
}) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final route = appDialogRoute<bool>(
    context: context,
    builder: (_) => Dialog(
      child: LoadingWidget(
        progress: progress,
        msg: tr('plugin.pl_player.view.view.msg_939c2974'),
      ),
    ),
  );
  var cancelled = false;
  final dismissed = navigator.push(route).then((done) {
    if (done != true) {
      cancelled = true;
      cancel();
    }
  });
  final span = appPerformance.begin(Operation.webpEncode);
  var result = Outcome.failed;
  try {
    final success = await convert();
    if (cancelled || !route.isActive) {
      result = Outcome.cancelled;
    } else if (success) {
      result = Outcome.success;
    }
  } finally {
    span?.end(result);
    if (route.isCurrent) {
      navigator.pop(true);
    } else if (route.isActive) {
      navigator.removeRoute(route, true);
    }
    await dismissed;
  }
  return result;
}
