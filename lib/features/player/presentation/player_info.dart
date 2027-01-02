import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/motion/modal.dart';
import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart'
    show DecoderDetails, NativePlayer;
import 'package:pilinarafuture/utils/utils.dart';

/// Snapshot decoder properties while the requesting surface is still active.
/// Values stay local. Copy only the field explicitly selected by the user.
void showPlayerInfo(BuildContext context, {required NativePlayer player}) {
  final state = player.state;
  final hwdec = player.propertyWhenReady('hwdec-current') ?? '—';
  final vo = player.propertyWhenReady('current-vo') ?? '—';
  final af = player.propertyWhenReady('af') ?? '—';
  final volume =
      '${(double.tryParse(player.propertyWhenReady('volume') ?? '') ?? state.volume).toStringAsFixed(1)}%';
  final dimensions = (state.width, state.height);
  final tracks = (state.track.audio.toString(), state.track.video.toString());
  final params = (state.audioParams.toString(), state.videoParams.toString());
  final playlist = state.playlist.toString();
  final rate = state.rate;

  Widget field(String title, String key, Object? value, {String? display}) =>
      ListTile(
        dense: true,
        title: Text(title),
        subtitle: Text(display ?? value.toString()),
        onTap: () => Utils.copyText('$key\n$value'),
      );

  showAppDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(tr('pages.video.widgets.header_control.text_e3c4de28')),
      contentPadding: const EdgeInsets.only(top: 16),
      content: Material(
        type: MaterialType.transparency,
        child: ListTileTheme(
          contentPadding: const .symmetric(horizontal: 24),
          child: SingleChildScrollView(
            child: Column(
              children: [
                field(
                  tr('pages.video.widgets.header_control.text_d4055faf'),
                  'Resolution',
                  '${dimensions.$1}x${dimensions.$2}',
                  display: tr(
                    'pages.video.widgets.header_control.text_410196c8',
                    [dimensions.$1, dimensions.$2],
                  ),
                ),
                field(
                  tr('pages.video.widgets.header_control.text_5ce1134e'),
                  'VideoParams',
                  params.$2,
                ),
                field(
                  tr('pages.video.widgets.header_control.text_034f0d22'),
                  'AudioParams',
                  params.$1,
                ),
                field(
                  tr('pages.video.widgets.header_control.text_d357175c'),
                  'Media',
                  playlist,
                ),
                field(
                  tr('pages.video.widgets.header_control.text_a6323d9b'),
                  'AudioTrack',
                  tracks.$1,
                ),
                field(
                  tr('pages.video.widgets.header_control.text_ff065fc4'),
                  'VideoTrack',
                  tracks.$2,
                ),
                field(
                  tr('pages.video.widgets.header_control.text_c549779d'),
                  'rate',
                  rate,
                ),
                field(
                  tr('pages.video.widgets.header_control.text_b10fb966'),
                  'Volume',
                  volume,
                ),
                field(
                  tr('pages.video.widgets.header_control.text_9b31d4ed'),
                  'AF',
                  af,
                  display: af.isEmpty
                      ? tr('pages.video.widgets.header_control.text_140bedbf')
                      : null,
                ),
                field(
                  tr('pages.video.widgets.header_control.text_eb3b9536'),
                  'hwdec',
                  hwdec,
                ),
                field(
                  tr('pages.video.widgets.header_control.text_d94f25c2'),
                  'VO',
                  vo,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => dismissRoute(context),
          child: Text(
            tr('pages.video.widgets.header_control.text_fac2a67a'),
            style: TextStyle(color: ColorScheme.of(context).outline),
          ),
        ),
      ],
    ),
  );
}
