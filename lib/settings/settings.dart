import 'package:pilinarafuture/models/common/video/video_decode_type.dart'
    show VideoDecodeFormatType;
import 'package:pilinarafuture/models/common/dynamic/up_panel_position.dart'
    show UpPanelPosition;
import 'package:get/get.dart' show Transition;
import 'package:pilinarafuture/models/common/theme/theme_type.dart'
    show ThemeType;
import 'package:pilinarafuture/models/common/super_chat_type.dart'
    show SuperChatType;
import 'package:pilinarafuture/models/common/super_chat_time_type.dart'
    show SuperChatTimeType;
import 'package:pilinarafuture/models/common/video/subtitle_pref_type.dart'
    show SubtitlePrefType;
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart'
    show SkipType;
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart'
    show ReplySortType;
import 'package:pilinarafuture/models/common/nav_bar_config.dart'
    show NavigationBarType;
import 'package:pilinarafuture/models/common/msg/msg_unread_type.dart'
    show MsgUnReadType;
import 'package:pilinarafuture/models/common/member/tab_type.dart'
    show MemberTabType;
import 'package:pilinarafuture/plugin/pl_player/models/fullscreen_mode.dart'
    show FullScreenMode;
import 'package:pilinarafuture/models/common/follow_order_type.dart'
    show FollowOrderType;
import 'package:pilinarafuture/models/common/floating_nav_bar_style.dart'
    show FloatingNavBarStyle;
import 'package:flex_seed_scheme/flex_seed_scheme.dart' show FlexSchemeVariant;
import 'package:pilinarafuture/models/common/dynamic/dynamics_type.dart'
    show DynamicsTabType;
import 'package:pilinarafuture/models/common/dynamic/dynamic_badge_mode.dart'
    show DynamicBadgeMode;
import 'package:pilinarafuture/models/common/danmaku/danmaku_font_sync_mode.dart'
    show DanmakuFontSyncMode;
import 'package:pilinarafuture/models/common/video/cdn_type.dart' as cdn;
import 'package:pilinarafuture/plugin/pl_player/models/bottom_progress_behavior.dart'
    show BtmProgressBehavior;
import 'package:pilinarafuture/models/common/bar_hide_type.dart'
    show BarHideType;
import 'package:pilinarafuture/models/user/danmaku_rule.dart';
import 'package:collection/collection.dart';
import 'package:pilinarafuture/models/common/video/author_play_speed.dart';
import 'package:pilinarafuture/plugin/pl_player/models/play_repeat.dart';
import 'package:hive_ce/hive.dart' show Box;
import 'package:material_ui/material_ui.dart' show Icons, IconData;
import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/utils/storage.dart';

part 'catalog.g.dart';

const prefs = Settings();

sealed class PreferenceKey<T> {
  const PreferenceKey();
  String get address;
  Change get clear => Change._(address, null);
}

sealed class ReadKey<T> extends PreferenceKey<T> {
  const ReadKey._(this.address, this.initial);
  @override
  final String address;
  final T initial;
  T decode(Object? raw) => raw is T ? raw : initial;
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
  Future<void> setOrRemove(T? value) =>
      value == null ? prefs.remove(this) : prefs.write(to(value));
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

final class BoolKey extends ReadKey<bool> {
  const BoolKey._(super.address, super.initial) : super._();
  Change to(bool value) => Change._(address, value);
}

sealed class NumericKey<T extends num> extends ReadKey<T> {
  const NumericKey._(super.address, super.initial, this.min, this.max)
    : super._();
  final num? min, max;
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
      raw is num && raw.isFinite ? normalize(raw.toDouble()) : initial;
  Change to(double value) {
    if (!valid(value)) throw ArgumentError(address);
    return _checked(normalize(value));
  }
}

final class TextKey extends ReadKey<String> {
  const TextKey._(super.address, super.initial) : super._();
  Change to(String value) => Change._(address, value);
}

final class BackgroundKey extends ReadKey<ShortsBackgroundMode> {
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

final class AuthorsKey extends ReadKey<Map<int, AuthorPlaySpeed>> {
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

final class SpeedsKey extends ReadKey<List<double>> {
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

final class RepeatKey extends ReadKey<PlayRepeat> {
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

final class Settings {
  const Settings();
  Box<dynamic> _box(String address) => address.startsWith('video.')
      ? GStorage.video
      : address.startsWith('localCache.')
      ? GStorage.localCache
      : GStorage.setting;
  static final _prefix = RegExp(r'^(video|localCache)\.');
  String _path(String address) => address.replaceFirst(_prefix, '');
  Object? _stored(String address) {
    final path = _path(address).split('.');
    Object? value = _box(address).get(path.first);
    for (final segment in path.skip(1)) {
      if (value is! Map) return null;
      value = value[segment];
    }
    return value;
  }

  Future<void> clearAll() async {
    await Future.wait([GStorage.setting.clear(), GStorage.video.clear()]);
  }

  Stream<String> get changes =>
      GStorage.setting.watch().map((event) => event.key as String);
  bool contains(PreferenceKey<Object> key) => _stored(key.address) != null;
  Stream<T?> watchStored<T extends Object>(StoredKey<T> key) =>
      _box(key.address).watch(key: _path(key.address)).map((_) => stored(key));
  T? stored<T extends Object>(StoredKey<T> key) =>
      key._checked(_stored(key.address));
  Future<void> remove<T extends Object>(StoredKey<T> key) =>
      _box(key.address).delete(_path(key.address));
  T read<T>(ReadKey<T> key) => key.decode(_stored(key.address));
  bool modified<T>(ReadKey<T> key) => _stored(key.address) != null;
  Future<void> write(Change change) => writeAll([change]);
  Future<void> resetAll(Iterable<PreferenceKey<Object>> keys) =>
      writeAll([for (final key in keys) key.clear]);
  Future<void> writeChanged(List<Change> changes) => writeAll([
    for (final change in changes)
      if (!const DeepCollectionEquality().equals(
        _stored(change.address),
        change.value,
      ))
        change,
  ]);
  Future<void> writeAll(List<Change> changes) async {
    if (changes.isEmpty) return;
    final box = _box(changes.first.address);
    final roots = <String, Object?>{};
    final seen = <String>{};
    for (final change in changes) {
      if (!seen.add(change.address)) throw ArgumentError(change.address);
      if (_box(change.address) != box) throw ArgumentError('批量修改需属于同一存储区');
      final root = _path(change.address).split('.').first;
      roots[root] = _patch(
        change.address,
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

  Object? _patch(String address, Object? old, Object? value) {
    final path = _path(address).split('.');
    if (path.length == 1) return value;
    Map<String, Object?> copy(Object? v) =>
        v is Map ? Map<String, Object?>.from(v) : {};
    final root = copy(old);
    var current = root;
    for (var i = 1; i < path.length - 1; i++) {
      final next = copy(current[path[i]]);
      current[path[i]] = next;
      current = next;
    }
    if (value == null) {
      current.remove(path.last);
    } else {
      current[path.last] = value;
    }
    return root;
  }

  Future<void> reset<T>(ReadKey<T> key) {
    final box = _box(key.address);
    final root = _path(key.address).split('.').first;
    final value = _patch(key.address, box.get(root), null);
    if (value == null || value is Map && value.isEmpty) return box.delete(root);
    return box.put(root, value);
  }

  Stream<T> watch<T>(ReadKey<T> key) => Stream<T>.multi((sink) {
    final sub = _box(key.address)
        .watch(key: _path(key.address).split('.').first)
        .listen(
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

enum SettingAction {
  networkProxy,
  clearCache,
  extraSetting,
  playSpeedSet,
  reading,
  speech,
  aiReplies,
  styleSetting,
  recommendSetting,
  dynamicsSetting,
  playSetting,
  videoSetting,
  loudnessSetting,
  dmSetting,
  fullscreenSetting,
  replySetting,
  aiSetting,
  privacySetting,
  roamingSetting,
  customRules,
  webdavSetting,
  about,
  playbackDiagnostics,
}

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
