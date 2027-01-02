import 'package:pilinarafuture/models/common/audio_normalization.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/sound.dart';
import 'package:pilinarafuture/state/signals.dart';

enum LoudnessParameter {
  target(
    K.loudnessTarget,
    AudioNormalization.minTargetLufs,
    AudioNormalization.maxTargetLufs,
    1,
    AudioNormalization.defaultTargetLufs,
  ),
  strength(
    K.loudnessStrength,
    AudioNormalization.minStrength,
    AudioNormalization.maxStrength,
    5,
    AudioNormalization.defaultStrength,
  );

  const LoudnessParameter(
    this.key,
    this.min,
    this.max,
    this.step,
    this.initial,
  );

  final StoredKey<int> key;
  final int min, max, step, initial;
  int get divisions => (max - min) ~/ step;
  int normalize(num raw) =>
      ((raw.clamp(min, max) - min) / step).round() * step + min;
  int read(SoundFilters filters) => switch (this) {
    target => filters.targetLufs,
    strength => filters.strength,
  };
}

typedef _State = ({
  SoundFilters filters,
  String lastEnabled,
  bool showButton,
});

/// Shared editor for the playback sheet and the settings page. Read through
/// the same buffered preferences synchronously on edits. Box notifications
/// also catch imports or changes made by another editor.
final class LoudnessControl {
  LoudnessControl(this._settings, {this._onFilters}) {
    _state = signal(_read());
    _detach = _settings.observe({for (final key in _keys) key: refresh});
  }

  final Settings _settings;
  final void Function()? _onFilters;
  late final Signal<_State> _state;
  late final void Function() _detach;
  bool _closed = false;

  static const _keys = <PreferenceKey<Object>>[
    K.audioNormalization,
    K.lastEnabledAudioNormalization,
    K.fallbackNormalization,
    K.loudnessTarget,
    K.loudnessStrength,
    K.showPlayerLoudnessBtn,
  ];

  _State _read() => (
    filters: _settings.filters,
    lastEnabled: _settings.lastEnabledAudioNormalization,
    showButton: _settings.showPlayerLoudnessBtn,
  );

  SoundFilters get filters => _state.value.filters;
  bool get showButton => _state.value.showButton;
  bool get enabled => AudioNormalization.isEnabledConfig(filters.config);
  String get preferred => enabled ? filters.config : _state.value.lastEnabled;
  bool get usesLoudnorm =>
      preferred == AudioNormalization.loudnormCode ||
      AudioNormalization.loudnormRegExp.hasMatch(preferred);
  bool get isDefault =>
      filters.config == AudioNormalization.bewlyCode &&
      filters.targetLufs == AudioNormalization.defaultTargetLufs &&
      filters.strength == AudioNormalization.defaultStrength &&
      showButton;

  void refresh() {
    if (_closed) return;
    final next = _read();
    final last = _state.peek();
    if (next == last) return;
    _state.value = next;
    if (next.filters != last.filters) _onFilters?.call();
  }

  void _save(List<Change> changes) {
    if (_closed) return;
    _settings.writeChanged(changes);
    refresh();
  }

  void toggle([bool? value]) {
    if (value ?? !enabled) {
      select(preferred);
    } else {
      select(AudioNormalization.disableCode);
    }
  }

  void select(String input, {bool fallback = false}) {
    final trimmed = input.trim();
    final mode = trimmed.isEmpty ? AudioNormalization.disableCode : trimmed;
    if (fallback) {
      _save([K.fallbackNormalization.to(mode)]);
      return;
    }
    _save([
      K.audioNormalization.to(mode),
      if (AudioNormalization.isEnabledConfig(mode))
        K.lastEnabledAudioNormalization.to(mode)
      else if (enabled)
        K.lastEnabledAudioNormalization.to(filters.config),
    ]);
  }

  void change(LoudnessParameter parameter, num raw) {
    if (!raw.isFinite) return;
    final value = parameter.normalize(raw);
    if (enabled && parameter.read(filters) == value) return;
    _save([
      if (!enabled) ...[
        K.audioNormalization.to(AudioNormalization.bewlyCode),
        K.lastEnabledAudioNormalization.to(AudioNormalization.bewlyCode),
      ],
      parameter.key.to(value),
    ]);
  }

  void show(bool value) => _save([K.showPlayerLoudnessBtn.to(value)]);

  /// The player reset preserves the fallback chosen in advanced settings.
  void reset({bool includeFallback = false}) {
    if (_closed) return;
    _settings.resetAll([
      for (final key in _keys)
        if (includeFallback || key != K.fallbackNormalization) key,
    ]);
    refresh();
  }

  void close() {
    if (_closed) return;
    _closed = true;
    _detach();
  }
}
