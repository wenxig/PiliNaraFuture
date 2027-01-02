import 'package:material_ui/material_ui.dart';
import 'package:signals_flutter/signals_flutter.dart' show SignalBuilder;

import 'package:pilinarafuture/design/icon_button.dart';
import 'package:pilinarafuture/design/menu/popup.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Each selector listens to its own choice. The queue reads the latest
/// values at confirmation, without replacing the open sheet or scroll area.
class DownloadQualityBar extends StatelessWidget {
  const DownloadQualityBar({
    super.key,
    required this.video,
    required this.audio,
    required this.cachePlayback,
    required this.toggleCache,
    this.trailing,
  });
  final Signal<VideoQuality> video;
  final Signal<AudioQuality> audio;
  final bool Function() cachePlayback;
  final VoidCallback toggleCache;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.of(context);
    Widget choice<T extends BaseQuality>(
      String label,
      Signal<T> current,
      List<T> options,
    ) => SignalBuilder(
      builder: (context) => StaticPopupMenuButton<T>(
        initialValue: current.value,
        onSelected: (value) => current.value = value,
        itemBuilder: (_) => [
          for (final option in options)
            PopupMenuItem(value: option, child: Text(option.desc)),
        ],
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(label, style: TextStyle(color: scheme.onSurfaceVariant)),
              Flexible(
                child: Text(
                  current.value.desc,
                  overflow: TextOverflow.ellipsis,
                  maxLines: 1,
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Wrap(
              spacing: 12,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                choice(
                  tr('pages.video.download_panel.view.text_193aa16e'),
                  video,
                  VideoQuality.values,
                ),
                choice(
                  tr('pages.video.download_panel.view.text_94bc46d4'),
                  audio,
                  AudioQuality.values,
                ),
                SignalBuilder(
                  builder: (_) {
                    final enabled = cachePlayback();
                    return iconButton(
                      size: 34,
                      iconSize: 20,
                      tooltip: tr(
                        'pages.video.download_panel.view.tooltip_47b3554c',
                      ),
                      onPressed: toggleCache,
                      icon: Icon(
                        enabled
                            ? Icons.subtitles_outlined
                            : Icons.subtitles_off_outlined,
                        color: enabled
                            ? scheme.onSurfaceVariant
                            : scheme.outline,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}
