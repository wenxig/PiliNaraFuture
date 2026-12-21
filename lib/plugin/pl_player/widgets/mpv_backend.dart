part of 'mpv_convert_webp_native.dart';

extension _MpvBackend on MpvConvertWebp {
  Future<void> _create(bool enableHA) async {
    _ctx = await Initializer.create(
      _mpv,
      _onEvent,
      options: {
        ..._options(enableHA),
        'ovcopts': 'preset=${preset.flag}',
        if (enableHA) 'vo': 'gpu',
      },
    );
  }

  void _setHeaders() {
    NativePlayer.setHeader(
      _mpv,
      _ctx,
      userAgent: BrowserUa.pc,
      referer: HttpString.baseUrl,
    );
  }

  void _destroy() {
    _mpv.mpv_terminate_destroy(_ctx);
  }
}
