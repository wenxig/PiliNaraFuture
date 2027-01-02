import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Decoder property identifiers are protocol values, independent of locale.
enum PictureParameter {
  brightness('brightness', K.videoBrightness),
  contrast('contrast', K.videoContrast),
  saturation('saturation', K.videoSaturation),
  gamma('gamma', K.videoGamma),
  hue('hue', K.videoHue),
  delay('audio-delay', K.audioDelayMs, min: -1000, max: 1000, step: 10);

  const PictureParameter(
    this.property,
    this.key, {
    this.min = -100,
    this.max = 100,
    this.step = 1,
  });

  final String property;
  final StoredKey<int> key;
  final int min, max, step;
  int get divisions => (max - min) ~/ step;

  int read(Settings settings) => (settings.stored(key) ?? 0).clamp(min, max);
  int normalize(num value) => (value.clamp(min, max) / step).round() * step;
  String encode(int value) =>
      this == delay ? (value / 1000).toString() : value.toString();
}

typedef PictureOutput = void Function(String property, String value);

/// An in-memory preview per decoder. Only user edits go to the existing
/// buffered settings store, which also flushes when the application pauses.
final class PlaybackPicture {
  PlaybackPicture(
    this._settings, {
    required this._temporary,
    required this._available,
    required this._output,
    required this._onFailure,
  });

  final Settings _settings;
  final bool _temporary;
  final bool Function() _available;
  final PictureOutput? Function() _output;
  final void Function() _onFailure;
  late final _values = {
    for (final parameter in PictureParameter.values)
      parameter: signal(_temporary ? 0 : parameter.read(_settings)),
  };
  bool _closed = false;

  int operator [](PictureParameter parameter) => _values[parameter]!.value;
  bool get isDefault => _values.values.every((state) => state.value == 0);

  void change(PictureParameter parameter, num raw) {
    if (_closed || !raw.isFinite) return;
    final value = parameter.normalize(raw);
    final state = _values[parameter]!;
    if (state.peek() == value) return;
    state.value = value;
    if (_available()) _send(_output(), parameter, value);
    if (!_temporary) _settings.write(parameter.key.to(value));
  }

  void reset() {
    if (_closed) return;
    for (final state in _values.values) {
      state.value = 0;
    }
    apply();
    if (!_temporary) {
      _settings.writeChanged([
        for (final parameter in PictureParameter.values) parameter.key.to(0),
      ]);
    }
  }

  void apply([PictureOutput? target]) {
    if (_closed || !_available()) return;
    final output = target ?? _output();
    if (output == null) return;
    for (final entry in _values.entries) {
      _send(output, entry.key, entry.value.peek());
    }
  }

  void _send(PictureOutput? output, PictureParameter parameter, int value) {
    try {
      output?.call(parameter.property, parameter.encode(value));
    } catch (_) {
      // A backend may lack a single filter. Keep applying the remaining ones.
      _onFailure();
    }
  }

  void close() => _closed = true;
}
