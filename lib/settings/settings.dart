import 'package:material_ui/material_ui.dart' show Icons, IconData;
import 'package:pilinarafuture/models/shorts_background_mode.dart';
import 'package:pilinarafuture/utils/storage.dart';

part 'catalog.g.dart';

const prefs = Settings();

sealed class ReadKey<T> {
  const ReadKey._(this.address, this.initial);
  final String address;
  final T initial;
  T decode(Object? raw) => raw is T ? raw : initial;
}

final class Change {
  const Change._(this.address, this.value);
  final String address;
  final Object value;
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
  const DoubleKey._(super.address, super.initial, super.min, super.max)
    : super._();
  @override
  double decode(Object? raw) =>
      raw is num && raw.isFinite ? raw.toDouble() : initial;
  Change to(double value) => _checked(value);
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

final class Settings {
  const Settings();
  T read<T>(ReadKey<T> key) => key.decode(GStorage.setting.get(key.address));
  bool modified<T>(ReadKey<T> key) => GStorage.setting.containsKey(key.address);
  Future<void> write(Change change) =>
      GStorage.setting.put(change.address, change.value);
  Future<void> reset<T>(ReadKey<T> key) => GStorage.setting.delete(key.address);
  Stream<T> watch<T>(ReadKey<T> key) => Stream<T>.multi((sink) {
    final sub = GStorage.setting
        .watch(key: key.address)
        .listen(
          (_) => sink.add(read(key)),
          onError: sink.addError,
          onDone: sink.close,
        );
    sink.onCancel = sub.cancel;
    sink.add(read(key));
  }).distinct();
}

enum BackupPolicy { standard, secret, device, cache }

enum SettingAction {
  clearCache,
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
    this.children = const [],
  });
  final String id, title;
  final String? description, confirm;
  final IconData? icon;
  final ReadKey<Object>? field;
  final SettingAction? action;
  final List<Node> children;
}
