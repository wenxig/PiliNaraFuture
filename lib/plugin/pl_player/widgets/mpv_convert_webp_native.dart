// ignore_for_file: implementation_imports

import 'dart:ffi';

import 'package:media_kit/ffi/src/allocation.dart';
import 'package:media_kit/ffi/src/utf8.dart';
import 'package:media_kit/generated/libmpv/bindings.dart' as generated;
import 'package:media_kit/media_kit.dart';
import 'package:media_kit/src/player/native/core/initializer.dart';

import 'package:pilinarafuture/features/video/data/encoding_job.dart';
import 'package:pilinarafuture/http/browser_ua.dart';
import 'package:pilinarafuture/http/constants.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/webp_preset.dart';
import 'package:pilinarafuture/settings/playback.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

part 'mpv_backend.dart';

class MpvConvertWebp {
  final _mpv = NativePlayer.mpv;
  late final Pointer<generated.mpv_handle> _ctx;
  final _job = EncodingJob<Pointer<generated.mpv_handle>>();

  bool _loaded = false;
  bool _failed = false;

  final String url;
  final String outFile;
  final double start;
  final double duration;
  final Signal<double>? progress;
  final WebpPreset preset;

  MpvConvertWebp(
    this.url,
    this.outFile,
    this.start,
    double end, {
    this.progress,
    this.preset = WebpPreset.def,
  }) : duration = end - start;

  Map<String, String> _options(bool enableHA) => {
    'idle': 'once',
    'o': outFile,
    'start': start.toStringAsFixed(3),
    'end': (start + duration).toStringAsFixed(3),
    'of': 'webp',
    'ovc': 'libwebp_anim',
    'ofopts': 'loop=0',
    if (enableHA)
      'hwdec':
          '${prefs.hardwareDecoding},auto-copy', // transcode only support copy
  };

  void _start(Pointer<generated.mpv_handle> handle) {
    _ctx = handle;
    _mpv.mpv_request_event(
      _ctx,
      generated.mpv_event_id.MPV_EVENT_VIDEO_RECONFIG,
      0,
    );
    _setHeaders();
    if (progress != null) {
      _observeProperty('time-pos');
    }
    // URLs and signed request parameters can occur in even error-level logs.
    // Ask only for failures. Never forward the native text to diagnostics.
    final level = 'error'.toNativeUtf8();
    _mpv.mpv_request_log_messages(_ctx, level);
    calloc.free(level);
    if (!_command(['loadfile', url])) dispose();
  }

  void dispose() => _job.finish(false);

  Future<bool> convert() => _job.run(
    acquire: () => _create(prefs.read(K.enableHA)),
    start: _start,
    release: (handle) {
      try {
        Initializer.dispose(handle);
      } finally {
        _mpv.mpv_terminate_destroy(handle);
      }
    },
  );

  void _onEvent(Pointer<generated.mpv_event> event) {
    if (_job.finished) return;
    switch (event.ref.event_id) {
      case generated.mpv_event_id.MPV_EVENT_PROPERTY_CHANGE:
        final prop = event.ref.data.cast<generated.mpv_event_property>().ref;
        if (prop.name.toDartString() == 'time-pos' &&
            prop.format == generated.mpv_format.MPV_FORMAT_DOUBLE) {
          final position = prop.data.cast<Double>().value;
          if (position.isFinite && duration > 0) {
            progress?.value = ((position - start) / duration).clamp(0, 1);
          }
        }
        break;
      case generated.mpv_event_id.MPV_EVENT_FILE_LOADED:
        _loaded = true;
      case generated.mpv_event_id.MPV_EVENT_LOG_MESSAGE:
        _failed = true;
      case generated.mpv_event_id.MPV_EVENT_SHUTDOWN:
        final success = _loaded && !_failed;
        if (success) progress?.value = 1;
        _job.finish(success);
    }
  }

  bool _command(List<String> args) {
    final pointers = args.map((e) => e.toNativeUtf8()).toList();
    final arr = calloc<Pointer<Uint8>>(pointers.length + 1);
    for (int i = 0; i < args.length; i++) {
      arr[i] = pointers[i];
    }

    try {
      return _mpv.mpv_command(_ctx, arr) >= 0;
    } finally {
      calloc.free(arr);
      pointers.forEach(calloc.free);
    }
  }

  void _observeProperty(String property) {
    final name = property.toNativeUtf8();
    _mpv.mpv_observe_property(
      _ctx,
      property.hashCode,
      name,
      generated.mpv_format.MPV_FORMAT_DOUBLE,
    );

    calloc.free(name);
  }
}
