import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/build_config.dart';
import 'package:pilinarafuture/services/playback_diagnostics.dart';
import 'package:pilinarafuture/utils/utils.dart';
import 'package:material_ui/material_ui.dart';

class PlaybackDiagnosticsPage extends StatelessWidget {
  const PlaybackDiagnosticsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<List<String>>(
      valueListenable: PlaybackDiagnostics.entries,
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
                        ...entries,
                      ].join('\n'),
                    ),
            ),
            IconButton(
              tooltip: tr(
                'pages.setting.pages.playback_diagnostics.tooltip_cca50ac5',
              ),
              icon: const Icon(Icons.delete_outline),
              onPressed: entries.isEmpty ? null : PlaybackDiagnostics.clear,
            ),
          ],
        ),
        body: entries.isEmpty
            ? Center(
                child: Text(
                  tr('pages.setting.pages.playback_diagnostics.text_9e374918'),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: entries.length,
                separatorBuilder: (_, _) => const Divider(),
                itemBuilder: (context, index) =>
                    SelectableText(entries[entries.length - 1 - index]),
              ),
      ),
    );
  }
}
