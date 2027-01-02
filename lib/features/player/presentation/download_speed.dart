import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/player/application/bandwidth.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';

class PlaybackDownloadSpeed extends StatelessWidget {
  const PlaybackDownloadSpeed({
    super.key,
    required this.controller,
    this.alwaysVisible = false,
    this.inlineColor,
  });

  final PlPlayerController controller;
  final bool alwaysVisible;
  final Color? inlineColor;

  @override
  Widget build(BuildContext context) {
    if (!alwaysVisible && !TickerMode.valuesOf(context).enabled) {
      return _display(null);
    }
    return ValueListenableBuilder<TransferRate?>(
      valueListenable: controller.bandwidth,
      builder: (_, rate, _) => _display(rate),
    );
  }

  String _formatRate(double bytesPerSecond) {
    final kib = bytesPerSecond / 1024;
    return kib >= 1024
        ? '${(kib / 1024).toStringAsFixed(1)} MiB/s'
        : '${kib.toStringAsFixed(0)} KiB/s';
  }

  Widget _display(TransferRate? rate) {
    final appRate = rate?.application ?? false;
    final title = appRate
        ? tr('pages.video.widgets.playback_download_speed.text_7d76cc21')
        : tr('pages.video.widgets.playback_download_speed.text_de43684d');
    final value = rate == null ? '—' : _formatRate(rate.bytesPerSecond);
    final color = inlineColor;
    return Tooltip(
      message: appRate
          ? tr('pages.video.widgets.playback_download_speed.message_56719b1c')
          : tr('pages.video.widgets.playback_download_speed.message_05756d92'),
      child: color != null
          ? Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 2,
              children: [
                Icon(
                  Icons.speed_outlined,
                  size: 13,
                  color: color,
                  semanticLabel: title,
                ),
                Text(
                  appRate ? 'App $value' : value,
                  style: TextStyle(fontSize: 12, color: color),
                ),
              ],
            )
          : DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.55),
                borderRadius: const BorderRadius.all(Radius.circular(16)),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                child: Text(
                  '$title $value',
                  style: const TextStyle(fontSize: 12, color: Colors.white),
                ),
              ),
            ),
    );
  }
}
