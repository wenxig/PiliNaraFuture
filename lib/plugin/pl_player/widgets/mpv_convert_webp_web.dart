import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/webp_preset.dart';
import 'package:pilinarafuture/state/signals.dart';

class MpvConvertWebp {
  MpvConvertWebp(
    String url,
    String outFile,
    double start,
    double end, {
    Signal<double>? progress,
    WebpPreset preset = WebpPreset.def,
  });
  Future<bool> convert() => Future.error(
    UnsupportedError(
      tr('plugin.pl_player.widgets.mpv_convert_webp_web.error_1df18284'),
    ),
  );
  void dispose() {}
}
