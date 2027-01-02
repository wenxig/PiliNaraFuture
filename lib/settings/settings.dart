import 'package:collection/collection.dart';
import 'package:flex_seed_scheme/flex_seed_scheme.dart' show FlexSchemeVariant;
import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:hive_ce/hive.dart' show Box;
import 'package:material_ui/material_ui.dart' show Icons, IconData;

import 'package:pilinarafuture/domain/page_motion.dart';
import 'package:pilinarafuture/models/common/bar_hide_type.dart'
    show BarHideType;
import 'package:pilinarafuture/models/common/danmaku/danmaku_font_sync_mode.dart'
    show DanmakuFontSyncMode;
import 'package:pilinarafuture/models/common/dm_chart_source.dart';
import 'package:pilinarafuture/models/common/dynamic/dynamic_badge_mode.dart'
    show DynamicBadgeMode;
import 'package:pilinarafuture/models/common/dynamic/dynamics_type.dart'
    show DynamicsTabType;
import 'package:pilinarafuture/models/common/dynamic/up_panel_position.dart'
    show UpPanelPosition;
import 'package:pilinarafuture/models/common/floating_nav_bar_style.dart'
    show FloatingNavBarStyle;
import 'package:pilinarafuture/models/common/follow_order_type.dart'
    show FollowOrderType;
import 'package:pilinarafuture/models/common/member/tab_type.dart'
    show MemberTabType;
import 'package:pilinarafuture/models/common/msg/msg_unread_type.dart'
    show MsgUnReadType;
import 'package:pilinarafuture/models/common/nav_bar_config.dart'
    show NavigationBarType;
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart'
    show ReplySortType;
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart'
    show SkipType;
import 'package:pilinarafuture/models/common/super_chat_time_type.dart'
    show SuperChatTimeType;
import 'package:pilinarafuture/models/common/super_chat_type.dart'
    show SuperChatType;
import 'package:pilinarafuture/models/common/super_resolution_type.dart';
import 'package:pilinarafuture/models/common/theme/theme_type.dart'
    show ThemeType;
import 'package:pilinarafuture/models/common/video/author_play_speed.dart';
import 'package:pilinarafuture/models/common/video/cdn_type.dart' as cdn;
import 'package:pilinarafuture/models/common/video/play_repeat.dart';
import 'package:pilinarafuture/models/common/video/subtitle_pref_type.dart'
    show SubtitlePrefType;
import 'package:pilinarafuture/models/common/video/video_decode_type.dart'
    show VideoDecodeFormatType;
import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/models/user/danmaku_rule.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/plugin/pl_player/models/bottom_progress_behavior.dart'
    show BtmProgressBehavior;
import 'package:pilinarafuture/plugin/pl_player/models/fullscreen_mode.dart'
    show FullScreenMode;
import 'package:pilinarafuture/storage/boxes.dart';

part 'catalog.g.dart';

final prefs = Settings(localBoxes);

sealed class PreferenceKey<T> {
  const PreferenceKey();
  String get address;
  Change get clear => Change._(address, null);
}

sealed class ReadKey<T> extends PreferenceKey<T> {
  const ReadKey._(this.address);
  @override
  final String address;
  T _resolve(Settings settings, Object? raw);
  T readFrom(Settings settings) => settings.read(this);
}

sealed class _ValueKey<T> extends ReadKey<T> {
  const _ValueKey._(super.address, this.initial) : super._();
  final T initial;
  T decode(Object? raw) => raw is T ? raw : initial;
  @override
  T _resolve(Settings settings, Object? raw) => decode(raw);
}

/// A domain editor supplies defaults and runtime effects. Missing values stay
/// distinguishable from explicit zeroes, false and empty collections.
final class StoredKey<T extends Object> extends PreferenceKey<T> {
  const StoredKey._(this.address, this._decode, [this._domain]);
  final List<Enum>? _domain;
  @override
  final String address;
  final T? Function(Object?) _decode;
  T? _checked(Object? raw) {
    final value = _decode(raw);
    final domain = _domain;
    if (domain == null || value == null) return value;
    bool valid(Object? item) => switch (item) {
      int i => i >= 0 && i < domain.length,
      String name => domain.any((e) => e.name == name),
      _ => false,
    };
    return (value is List ? value.every(valid) : valid(value)) ? value : null;
  }

  bool accepts(Object? raw) => _checked(raw) != null;
  Change optional(T? value) => value == null ? clear : to(value);
  Change to(T value) =>
      Change._(address, _checked(value) ?? (throw ArgumentError(address)));
}

/// Stored ordinals are a wire format. Keep the enum type and the matching
/// domain together so an unrelated enum cannot supply the default or a write.
final class ChoiceKey<E extends Enum> extends StoredKey<int> {
  const ChoiceKey._(String address, this.values)
    : super._(address, _scalar<int>, values);
  final List<E> values;
  Change select(E value) => to(value.index);
}

Set<int>? _midSet(Object? raw) =>
    raw is Iterable ? raw.whereType<int>().toSet() : null;
Map<int, String>? _midMap(Object? raw) {
  if (raw is Set) {
    return {for (final mid in raw.whereType<int>()) mid: 'UID:$mid'};
  }
  if (raw is! Map) return null;
  final result = <int, String>{};
  for (final entry in raw.entries) {
    final mid = int.tryParse(entry.key.toString());
    if (mid != null && entry.value is String) {
      result[mid] = entry.value as String;
    }
  }
  return result;
}

int? _rounded(Object? raw) => raw is num && raw.isFinite
    ? raw.round()
    : raw is String
    ? int.tryParse(raw)
    : null;
T? _scalar<T>(Object? raw) => raw is T ? raw : null;
List<T>? _typedList<T>(Object? raw) =>
    raw is List && raw.every((e) => e is T) ? List<T>.unmodifiable(raw) : null;
List<num>? _numbers(Object? raw) => _typedList<num>(raw);
List<int>? _intList(Object? raw) => _typedList<int>(raw);
List<String>? _stringList(Object? raw) => _typedList<String>(raw);
List<Object?>? _list(Object? raw) => _typedList<Object?>(raw);
Map<String, T>? _typedMap<T>(Object? raw) =>
    raw is Map &&
        raw.keys.every((k) => k is String) &&
        raw.values.every((v) => v is T)
    ? Map<String, T>.unmodifiable(raw)
    : null;
Map<String, String>? _strings(Object? raw) => _typedMap<String>(raw);
Map<String, Object?>? _object(Object? raw) => _typedMap<Object?>(raw);

final class Change {
  const Change._(this.address, this.value);
  final String address;
  final Object? value;
}

enum _DeviceDefault { mobile, ios, videoHardware }

final class BoolKey extends ReadKey<bool> {
  const BoolKey._(super.address, bool value)
    : _value = value,
      _device = null,
      _source = null,
      super._();
  const BoolKey._forDevice(super.address, this._device)
    : _source = null,
      _value = null,
      super._();
  const BoolKey._inherit(super.address, this._source)
    : _device = null,
      _value = null,
      super._();
  final bool? _value;
  final _DeviceDefault? _device;
  final BoolKey? _source;

  bool get _derived =>
      _source != null || _device == _DeviceDefault.videoHardware;

  /// Include the installed decoder preference and every inherited switch.
  /// The generator rejects cycles between switches.
  Iterable<String> get _watchAddresses sync* {
    for (BoolKey? link = this; link != null; link = link._source) {
      yield link.address;
      if (link._device == _DeviceDefault.videoHardware) {
        yield K.hardwareDecoding.address;
      }
    }
  }

  /// An explicit false is a choice. Only an absent or invalid value reads
  /// from the platform or another setting. No default is written to storage.
  @override
  bool _resolve(Settings settings, Object? raw) {
    if (raw is bool) return raw;
    if (_source case final key?) return settings.read(key);
    return switch (_device) {
      .mobile => settings._device.mobile,
      .ios => settings._device.ios,
      .videoHardware =>
        !settings._virtualAndroid ||
            (settings.stored(K.hardwareDecoding)?.isNotEmpty ?? false),
      null => _value!,
    };
  }

  Change to(bool value) => Change._(address, value);
}

sealed class NumericKey<T extends num> extends _ValueKey<T> {
  const NumericKey._(super.address, super.initial, this.min, this.max)
    : super._();
  final num? min, max;

  /// Controls use the same domain and precision as persisted values.
  int? get divisions {
    if (min == null || max == null) return null;
    return switch (this) {
      IntKey() => (max! - min!).toInt(),
      DoubleKey key => key.divisionsFor(min!, max!),
    };
  }

  Change fromSlider(double value) => switch (this) {
    IntKey key => key.to(value.round()),
    DoubleKey key => key.to(value),
  };

  bool valid(num v) =>
      v.isFinite && (min == null || v >= min!) && (max == null || v <= max!);
  Change _checked(num v) {
    if (!valid(v) || v is! T) throw ArgumentError(address);
    return Change._(address, v);
  }
}

final class IntKey extends NumericKey<int> {
  const IntKey._(super.address, super.initial, super.min, super.max)
    : super._();

  // Apply the same range to old or externally edited values, without
  // overwriting the user's stored data when the application starts.
  @override
  int decode(Object? raw) => raw is int && valid(raw) ? raw : initial;

  Change to(int value) => _checked(value);
}

final class DoubleKey extends NumericKey<double> {
  const DoubleKey._(
    super.address,
    super.initial,
    super.min,
    super.max, [
    this.precision,
  ]) : super._();
  final int? precision;
  int get _scale => const [1, 10, 100, 1000][precision ?? 0];
  int? divisionsFor(num low, num high) =>
      precision == null ? null : ((high - low) * _scale).round();
  double normalize(double value) =>
      precision == null ? value : (value * _scale).round() / _scale;
  String format(double value) => precision == null
      ? value.toString()
      : normalize(value).toStringAsFixed(precision!);
  @override
  double decode(Object? raw) =>
      raw is num && valid(raw) ? normalize(raw.toDouble()) : initial;
  Change to(double value) {
    if (!valid(value)) throw ArgumentError(address);
    return _checked(normalize(value));
  }
}

final class TextKey extends _ValueKey<String> {
  const TextKey._(super.address, super.initial) : super._();
  Change to(String value) => Change._(address, value);
}

final class BackgroundKey extends _ValueKey<ShortsBackgroundMode> {
  const BackgroundKey._(super.address, super.initial) : super._();
  @override
  ShortsBackgroundMode decode(Object? raw) => switch (raw) {
    0 => ShortsBackgroundMode.blurredCover,
    1 => ShortsBackgroundMode.black,
    _ => initial,
  };
  Change to(ShortsBackgroundMode value) => Change._(address, switch (value) {
    ShortsBackgroundMode.blurredCover => 0,
    ShortsBackgroundMode.black => 1,
  });
}

final class AuthorsKey extends _ValueKey<Map<int, AuthorPlaySpeed>> {
  const AuthorsKey._(super.address, super.initial) : super._();
  @override
  Map<int, AuthorPlaySpeed> decode(Object? raw) =>
      Map.unmodifiable(decodeAuthorPlaySpeeds(raw));
  Change to(Map<int, AuthorPlaySpeed> value) {
    if (value.entries.any(
      (e) =>
          e.key != e.value.mid || !e.value.speed.isFinite || e.value.speed <= 0,
    )) {
      throw ArgumentError(address);
    }
    return Change._(address, encodeAuthorPlaySpeeds(value));
  }
}

final class SpeedsKey extends _ValueKey<List<double>> {
  const SpeedsKey._(super.address, super.initial) : super._();
  @override
  List<double> decode(Object? raw) =>
      raw is List && raw.every((e) => e is num && e.isFinite && e > 0)
      ? List<double>.unmodifiable(raw.cast<num>().map((e) => e.toDouble()))
      : initial;
  Change to(List<double> value) {
    if (value.any((v) => !v.isFinite || v <= 0)) throw ArgumentError(address);
    return Change._(address, List<double>.of(value));
  }
}

final class RepeatKey extends _ValueKey<PlayRepeat> {
  const RepeatKey._(super.address, super.initial) : super._();
  static const modes = [
    PlayRepeat.pause,
    PlayRepeat.listOrder,
    PlayRepeat.singleCycle,
    PlayRepeat.listCycle,
    PlayRepeat.autoPlayRelated,
  ];
  @override
  PlayRepeat decode(Object? raw) =>
      raw is int && raw >= 0 && raw < modes.length ? modes[raw] : initial;
  Change to(PlayRepeat value) => Change._(address, modes.indexOf(value));
}

/// Paths belong to the schema. Compile the storage target and nested keys
/// once per store, but never cache a value or skip validation on read.
final class _Location {
  _Location(this.box, this.root, this.children);

  final Box<dynamic> box;
  final String root;
  final List<String> children;

  Object? read() {
    Object? value = box.get(root);
    for (final segment in children) {
      if (value is! Map) return null;
      value = value[segment];
    }
    return value;
  }

  Object? patch(Object? old, Object? value) {
    if (children.isEmpty) return value;
    Map<String, Object?> copy(Object? v) =>
        v is Map ? Map<String, Object?>.from(v) : {};
    final result = copy(old);
    var current = result;
    for (var i = 0; i < children.length - 1; i++) {
      final next = copy(current[children[i]]);
      current[children[i]] = next;
      current = next;
    }
    if (value == null) {
      current.remove(children.last);
    } else {
      current[children.last] = value;
    }
    return result.isEmpty ? null : result;
  }

  Stream<Object?> get changes => box.watch(key: root);
}

final class Settings {
  Settings(this._boxes, {({bool mobile, bool ios})? device, bool? android})
    : isAndroid = android ?? PlatformUtils.isAndroid,
      _device =
          device ?? (mobile: PlatformUtils.isMobile, ios: PlatformUtils.isIOS);
  final ({bool mobile, bool ios}) _device;
  final bool isAndroid;
  bool _virtualAndroid = false;

  /// Set once before mounting the app. A failed capability check keeps the
  /// original platform default and never modifies a saved user preference.
  void configureAndroid({required bool physicalDevice}) {
    _virtualAndroid = isAndroid && !physicalDevice;
  }

  bool get isMobile => _device.mobile;
  bool get isIOS => _device.ios;

  final LocalBoxes _boxes;
  final _locations = <String, _Location>{};

  _Location _locate(String address) =>
      _locations[address] ??= _resolve(address);

  _Location _resolve(String address) {
    final parts = address.split('.');
    final (box, offset) = switch (parts.first) {
      'video' when parts.length > 1 => (_boxes.video, 1),
      'localCache' when parts.length > 1 => (_boxes.localCache, 1),
      _ => (_boxes.setting, 0),
    };
    return _Location(box, parts[offset], parts.sublist(offset + 1));
  }

  Future<void> clearAll() async {
    await Future.wait([_boxes.setting.clear(), _boxes.video.clear()]);
  }

  Stream<String> get changes =>
      _boxes.setting.watch().map((event) => event.key as String);
  bool contains(PreferenceKey<Object?> key) =>
      _locate(key.address).read() != null;
  Stream<T?> watchStored<T extends Object>(StoredKey<T> key) =>
      _locate(key.address).changes.map((_) => stored(key));
  T? stored<T extends Object>(StoredKey<T> key) =>
      key._checked(_locate(key.address).read());

  /// A read-only view over a stored collection. Writes replace the encoded
  /// value, including restores, direct box imports and rolled-back Hive writes.
  /// Compare its identity on every read so a frame never waits for a stream
  /// notification to see a change. The caller must freeze the decoded value.
  T Function() snapshot<T extends Object>(
    StoredKey<T> key,
    T Function(T? value) freeze,
  ) {
    Object? source;
    T? last;
    return () {
      final raw = _locate(key.address).read();
      final previous = last;
      if (previous != null && identical(source, raw)) return previous;
      final value = freeze(key._checked(raw));
      source = raw;
      last = value;
      return value;
    };
  }

  Future<void> remove<T extends Object>(StoredKey<T> key) => write(key.clear);
  T read<T>(ReadKey<T> key) => key._resolve(this, _locate(key.address).read());
  E choice<E extends Enum>(ChoiceKey<E> key, E fallback) {
    final index = stored(key);
    return index == null ? fallback : key.values[index];
  }

  bool modified<T>(ReadKey<T> key) => contains(key);
  Future<void> write(Change change) => writeAll([change]);
  Future<void> reset<T>(ReadKey<T> key) => write(key.clear);
  Future<void> resetAll(Iterable<PreferenceKey<Object>> keys) =>
      writeAll([for (final key in keys) key.clear]);
  Future<void> writeChanged(List<Change> changes) => writeAll([
    for (final change in changes)
      if (!const DeepCollectionEquality().equals(
        _locate(change.address).read(),
        change.value,
      ))
        change,
  ]);

  Future<void> writeAll(List<Change> changes) async {
    if (changes.isEmpty) return;
    final box = _locate(changes.first.address).box;
    final roots = <String, Object?>{};
    final seen = <String>{};
    for (final change in changes) {
      if (!seen.add(change.address)) throw ArgumentError(change.address);
      final location = _locate(change.address);
      if (location.box != box) throw ArgumentError('批量修改需属于同一存储区');
      final root = location.root;
      roots[root] = location.patch(
        roots.containsKey(root) ? roots[root] : box.get(root),
        change.value,
      );
    }
    final writes = <String, Object>{};
    final deletes = <String>[];
    for (final entry in roots.entries) {
      final value = entry.value;
      if (value == null) {
        deletes.add(entry.key);
      } else {
        writes[entry.key] = value;
      }
    }
    await Future.wait([
      if (writes.isNotEmpty) box.putAll(writes),
      if (deletes.isNotEmpty) box.deleteAll(deletes),
    ]);
  }

  /// Observe just the selected leaves, including stored keys without defaults.
  /// A parent map write is not a change to every sibling. No eager callback.
  /// [includePresence] also reports saving an explicit boolean equal to the
  /// value it inherited, so reset controls can follow the stored override.
  void Function() observe(
    Map<PreferenceKey<Object?>, void Function()> handlers, {
    bool includePresence = false,
  }) {
    final bindings = <Box<dynamic>, Map<String, List<void Function()>>>{};
    void bind(_Location field, void Function() run) {
      final box = bindings.putIfAbsent(field.box, () => {});
      box.putIfAbsent(field.root, () => []).add(run);
    }

    for (final entry in handlers.entries) {
      final key = entry.key;
      final field = _locate(key.address);
      if (key is BoolKey && key._derived) {
        var last = read(key);
        var saved = includePresence && contains(key);
        void sync() {
          final next = read(key);
          final present = includePresence && contains(key);
          if (next == last && present == saved) return;
          last = next;
          saved = present;
          entry.value();
        }

        for (final address in key._watchAddresses) {
          bind(_locate(address), sync);
        }
      } else {
        var last = field.read();
        bind(field, () {
          final current = field.read();
          if (const DeepCollectionEquality().equals(last, current)) return;
          last = current;
          entry.value();
        });
      }
    }
    var closed = false;
    final subscriptions = [
      for (final entry in bindings.entries)
        entry.key.watch().listen((event) {
          final callbacks = entry.value[event.key];
          if (callbacks == null) return;
          for (final run in callbacks) {
            if (closed) return;
            run();
          }
        }),
    ];
    return () {
      if (closed) return;
      closed = true;
      for (final sub in subscriptions) {
        sub.cancel();
      }
    };
  }

  Stream<T> watch<T>(ReadKey<T> key) => Stream<T>.multi((sink) {
    if (key case BoolKey(_derived: true)) {
      final stop = observe({key: () => sink.add(read(key))});
      sink
        ..onCancel = stop
        ..add(read(key));
      return;
    }
    final sub = _locate(key.address).changes.listen(
      (_) => sink.add(read(key)),
      onError: sink.addError,
      onDone: sink.close,
    );
    sink
      ..onCancel = sub.cancel
      ..add(read(key));
  }).distinct();
}

enum BackupPolicy { standard, secret, device, cache }

final class Node {
  const Node(
    this.id,
    this.title, {
    this.description,
    this.icon,
    this.field,
    this.action,
    this.confirm,
    this.mobileOnly = false,
    this.enabledBy,
    this.children = const [],
  });
  final String id, title;
  final String? description, confirm;
  final bool mobileOnly;
  final BoolKey? enabledBy;
  final IconData? icon;
  final ReadKey<Object>? field;
  final SettingAction? action;
  final List<Node> children;
}
