import 'package:get/get_rx/get_rx.dart';

import 'webp_preset.dart';

class MpvConvertWebp {
  MpvConvertWebp(
    String url,
    String outFile,
    double start,
    double end, {
    RxDouble? progress,
    WebpPreset preset = WebpPreset.def,
  });
  Future<bool> convert() => Future.error(UnsupportedError('此平台没有 mpv 动图编码器'));
  void dispose() {}
}
