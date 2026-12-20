part of 'mpv_convert_webp_native.dart';

extension _MpvBackend on MpvConvertWebp {
  Future<void> _create(bool enableHA) async {
    _ctx = await Initializer.create(
      _onEvent,
      options: {
        ..._options(enableHA),
        'ovcopts': 'preset=${preset.flag},compression_level=6',
        'vf': 'fps=12',
      },
    );
  }

  void _setHeaders() {
    _mpv.setHeader(
      _ctx,
      userAgent: BrowserUa.pc,
      referer: HttpString.baseUrl,
    );
  }

  void _destroy() {
    Timer(const Duration(seconds: 5), () => _mpv.mpv_terminate_destroy(_ctx));
  }
}
