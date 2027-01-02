import 'dart:async';

import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/state/signals.dart';

/// Both editors and the renderer use these same typed keys. In particular
/// the persisted primary opacity address has a historical spelling.
enum SubtitleLane {
  primary(
    K.subtitleFontScale,
    K.subtitleFontScaleFS,
    K.subtitleFontWeight,
    K.subtitleStrokeWidth,
    K.subtitleBgOpacity,
  ),
  secondary(
    K.subtitleSecondaryFontScale,
    K.subtitleSecondaryFontScaleFS,
    K.subtitleSecondaryFontWeight,
    K.subtitleSecondaryStrokeWidth,
    K.subtitleSecondaryBgOpacity,
  );

  const SubtitleLane(
    this.scale,
    this.fullscreenScale,
    this.weight,
    this.stroke,
    this.opacity,
  );

  final DoubleKey scale, fullscreenScale, stroke, opacity;
  final IntKey weight;

  List<NumericKey<num>> get fields => [
    scale,
    fullscreenScale,
    weight,
    stroke,
    opacity,
    if (this == .primary) ...[
      K.subtitlePaddingH,
      K.subtitlePaddingB,
    ] else
      K.subtitleSecondarySpacing,
  ];
  static final allFields = List<NumericKey<num>>.unmodifiable(
    values.expand((lane) => lane.fields),
  );
}

/// Preview only the edited values. Persisting a whole snapshot would replace
/// a concurrent change made in Settings or save temporary control clearance.
final class SubtitleAppearance {
  SubtitleAppearance(this._settings, {required this.onError}) {
    _stop = _settings.observe({
      for (final key in SubtitleLane.allFields) key: () => _sync(key),
      K.enableDragSubtitle: () =>
          _draggable.value = _settings.read(K.enableDragSubtitle),
    });
  }

  final Settings _settings;
  final void Function() onError;
  late final void Function() _stop;
  late final _values = {
    for (final key in SubtitleLane.allFields)
      key: signal(_settings.read(key).toDouble()),
  };
  late final _draggable = signal(_settings.read(K.enableDragSubtitle));
  final _pending = <NumericKey<num>, Change>{};
  bool _closed = false;

  bool get draggable => _draggable.value;
  double operator [](NumericKey<num> key) => _values[key]!.value;

  void _sync(NumericKey<num> key) {
    if (!_pending.containsKey(key)) {
      _values[key]!.value = _settings.read(key).toDouble();
    }
  }

  void preview(NumericKey<num> key, double raw) {
    if (_closed || !raw.isFinite) return;
    final state = _values[key]!;
    final change = key.fromSlider(
      raw.clamp(key.min!.toDouble(), key.max!.toDouble()),
    );
    final value = (change.value! as num).toDouble();
    if (state.peek() == value) return;
    if (_settings.read(key) == value) {
      _pending.remove(key);
    } else {
      _pending[key] = change;
    }
    state.value = value;
  }

  Future<void> save() async {
    if (_pending.isEmpty) return;
    final changes = Map.of(_pending);
    _pending.clear();
    try {
      await _settings.writeChanged(changes.values.toList());
    } catch (_) {
      if (!_closed) {
        changes.keys.forEach(_sync);
      }
      onError();
    }
  }

  Future<void> move(double bottom) {
    preview(K.subtitlePaddingB, bottom);
    return save();
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _stop();
    unawaited(save());
  }
}
