import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/build_config.dart';
import 'package:pilinarafuture/design/load_feedback.dart';
import 'package:pilinarafuture/design/motion/entry.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/services/playback_diagnostics.dart';
import 'package:pilinarafuture/utils/utils.dart';

class PlaybackDiagnosticsPage extends StatelessWidget {
  const PlaybackDiagnosticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<PlaybackLine>>(
      valueListenable: playbackDiagnostics,
      builder: (context, entries, _) => Scaffold(
        appBar: AppBar(
          title: Text(
            tr('pages.setting.pages.playback_diagnostics.text_806e72b0'),
          ),
          actions: [
            IconButton(
              tooltip: tr(
                'pages.setting.pages.playback_diagnostics.tooltip_01eeb554',
              ),
              icon: const Icon(Icons.copy_outlined),
              onPressed: entries.isEmpty
                  ? null
                  : () => Utils.copyText(
                      [
                        'PiliNaraFuture ${BuildConfig.versionName}+${BuildConfig.versionCode}',
                        for (final line in entries) line.text,
                      ].join('\n'),
                    ),
            ),
            IconButton(
              tooltip: tr(
                'pages.setting.pages.playback_diagnostics.tooltip_cca50ac5',
              ),
              icon: const Icon(Icons.delete_outline),
              onPressed: entries.isEmpty
                  ? null
                  : () => saveLocalChange(playbackDiagnostics.clear),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: EntryFade(
            key: ValueKey(entries.isEmpty),
            child: entries.isEmpty
                ? Center(
                    child: Text(
                      tr(
                        'pages.setting.pages.playback_diagnostics.text_9e374918',
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: entries.length,
                    findItemIndexCallback: (key) {
                      if (key is! ObjectKey) return null;
                      final index = entries.indexWhere(
                        (e) => identical(e, key.value),
                      );
                      return index < 0 ? null : entries.length - 1 - index;
                    },
                    separatorBuilder: (_, _) => const Divider(),
                    itemBuilder: (context, index) {
                      final entry = entries[entries.length - 1 - index];
                      return EntryFade(
                        key: ObjectKey(entry),
                        child: SelectableText(entry.text),
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}
