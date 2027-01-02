import 'package:collection/collection.dart';

enum ReviewStage {
  text('未下载正文模型'),
  image('未下载头像模型');

  const ReviewStage(this.missing);
  final String missing;
}

/// Stable persisted values. They are also embedded in exported feedback;
/// localized labels never replace them on disk.
enum ReviewPreset {
  textFirst(
    '正文先行',
    [.text, .image],
    {'textLowThreshold': 35, 'textHighThreshold': 50, 'imageThreshold': 70},
  ),
  aggressive(
    '激进',
    [.text, .image],
    {'textHighThreshold': 45, 'imageThreshold': 50},
  ),
  textOnly('纯正文', [.text], {'textHighThreshold': 50}),
  custom('自定义', [], {});

  const ReviewPreset(this.key, this.stages, this.thresholds);
  final String key;
  final List<ReviewStage> stages;
  final Map<String, int> thresholds;

  static ReviewPreset? fromKey(Object? key) {
    for (final preset in values) {
      if (preset.key == key) return preset;
    }
    return null;
  }
}

/// One immutable snapshot per settings revision, shared by all pending rows.
final class ReviewPolicy {
  ReviewPolicy._(this.values, this.preset, this.custom);

  static const defaults = {
    'enabled': true,
    'baselineEnabled': true,
    'baselineDate': '2026-09-01',
    'followRetention': true,
    'textLowThreshold': 35,
    'textHighThreshold': 50,
    'imageThreshold': 70,
    'preset': '正文先行',
    'customRules': ['text', 'image'],
    'logging': true,
  };

  final Map<String, Object> values;
  final ReviewPreset preset;
  final List<ReviewStage> custom;

  List<ReviewStage> get stages => preset == .custom ? custom : preset.stages;
  bool get enabled => values['enabled'] as bool;
  bool get baselineEnabled => values['baselineEnabled'] as bool;
  String get baselineDate => values['baselineDate'] as String;
  bool get followRetention => values['followRetention'] as bool;
  bool get logging => values['logging'] as bool;
  int get low => values['textLowThreshold'] as int;
  int get high => values['textHighThreshold'] as int;
  int get image => values['imageThreshold'] as int;
  late final int? baseline = enabled && baselineEnabled
      ? DateTime.parse(baselineDate).millisecondsSinceEpoch ~/ 1000
      : null;

  factory ReviewPolicy.read(Map<String, Object?>? saved) {
    final next = Map<String, Object>.of(defaults);
    final preset =
        ReviewPreset.fromKey(saved?['preset']) ?? ReviewPreset.textFirst;
    if (saved != null) {
      final legacy =
          saved['preset'] == '发送者先行' ||
          switch (saved['customRules']) {
            final List<Object?> rules => rules.contains('username'),
            _ => false,
          };

      if (legacy) next.addAll(preset.thresholds);
      for (final MapEntry(key: key, value: fallback) in defaults.entries) {
        final value = saved[key];
        if (fallback is bool && value is bool ||
            fallback is int &&
                !legacy &&
                value is int &&
                value >= 0 &&
                value <= 100 ||
            key == 'baselineDate' && value is String && _validDate(value)) {
          next[key] = value!;
        }
      }
    }
    if ((next['textLowThreshold'] as int) >=
        (next['textHighThreshold'] as int)) {
      next['textLowThreshold'] = defaults['textLowThreshold']!;
      next['textHighThreshold'] = defaults['textHighThreshold']!;
    }
    next['preset'] = preset.key;
    final order = _customOrder(saved?['customRules']);
    next['customRules'] = List<String>.unmodifiable(order.map((s) => s.name));
    return ReviewPolicy._(Map.unmodifiable(next), preset, order);
  }

  static List<ReviewStage> _customOrder(Object? raw) {
    if (raw is List &&
        raw.length == ReviewStage.values.length &&
        ReviewStage.values.every((stage) => raw.contains(stage.name))) {
      return List.unmodifiable(
        raw.map((key) => ReviewStage.values.byName(key as String)),
      );
    }
    return ReviewPreset.textFirst.stages;
  }

  static bool _validDate(String value) {
    if (value.length != 10) return false;
    final date = DateTime.tryParse(value);
    return date != null &&
        date.year >= 1900 &&
        date.year <= 9999 &&
        date.toIso8601String().split('T').first == value;
  }

  ReviewPolicy change(Map<String, Object?> fields) =>
      ReviewPolicy.read({...values, ...fields});

  ReviewPolicy select(ReviewPreset preset) => change({
    'preset': preset.key,
    if (preset != ReviewPreset.custom) 'textLowThreshold': 35,
    ...preset.thresholds,
  });

  bool sameSettings(ReviewPolicy other) =>
      const DeepCollectionEquality().equals(values, other.values);
}
