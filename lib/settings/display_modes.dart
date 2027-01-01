import 'dart:developer';

import 'package:flutter_displaymode/flutter_displaymode.dart';

import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/settings/settings.dart';

typedef DisplaySnapshot = ({
  List<DisplayMode> supported,
  DisplayMode active,
  DisplayMode preferred,
});

final displayModes = DisplayPreferences(
  supported: () => FlutterDisplayMode.supported,
  active: () => FlutterDisplayMode.active,
  preferred: () => FlutterDisplayMode.preferred,
  apply: FlutterDisplayMode.setPreferredMode,
  saved: () => prefs.stored(K.displayMode),
  persist: (mode) => prefs.write(K.displayMode.to(mode)),
);

/// The preference belongs to the window. The actual refresh rate is chosen
/// by Android and may be different (power saving, another display, etc.).
final class DisplayPreferences {
  DisplayPreferences({
    required this.supported,
    required this.active,
    required this.preferred,
    required this.apply,
    required this.saved,
    required this.persist,
  });
  final Future<List<DisplayMode>> Function() supported;
  final Future<DisplayMode> Function() active, preferred;
  final Future<void> Function(DisplayMode mode) apply;
  final String? Function() saved;
  final Future<void> Function(String) persist;

  Future<void> _tail = Future.value();
  Future<T> _run<T>(Future<T> Function() task) {
    // Share ordering with startup restore and selections from another page.
    final result = _tail.then(
      (_) => appPerformance.measure(Operation.displayMode, task),
    );
    _tail = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  /// Keep old strings byte-compatible. If Android renumbered a display
  /// only recover a unique resolution/rate match, never an ambiguous one.
  static DisplayMode resolve(Iterable<DisplayMode> modes, String label) {
    for (final mode in modes) {
      if (mode.toString() == label) return mode;
    }
    final start = label.indexOf(' ');
    if (start < 0 ||
        !RegExp(r'^#[0-9]+$').hasMatch(label.substring(0, start))) {
      return DisplayMode.auto;
    }
    final spec = label.substring(start);
    return modes.where((mode) => mode.toString().endsWith(spec)).singleOrNull ??
        DisplayMode.auto;
  }

  Future<void> restore() async {
    try {
      final label = saved();
      if (label == null || label == DisplayMode.auto.toString()) return;
      await _run(() async {
        final mode = resolve(await supported(), label);
        await apply(mode);
      });
    } catch (error) {
      // A detached Activity or unsupported device must not interrupt launch.
      log(
        'Display preference unavailable (${error.runtimeType})',
        name: 'platform.display',
      );
    }
  }

  Future<DisplaySnapshot> _read() async {
    final (modes, current, choice) = await (
      supported(),
      active(),
      preferred(),
    ).wait;
    // The plugin compares modes by resolution/rate, ignoring their window ID.
    // RadioGroup must never contain two equal entries.
    final unique = {DisplayMode.auto, ...modes};
    return (
      supported: List<DisplayMode>.unmodifiable(unique),
      active: current,
      preferred: choice,
    );
  }

  Future<DisplaySnapshot> read() => _run(_read);

  Future<DisplaySnapshot> select(DisplayMode choice) => _run(() async {
    final old = await preferred();
    final known = await supported();
    if (choice != DisplayMode.auto &&
        !known.any((m) => m.id == choice.id && m == choice)) {
      throw StateError('Display mode no longer available');
    }
    if (old != choice) await apply(choice);
    try {
      final result = await _read();
      if (result.preferred != choice) {
        throw StateError('Display preference rejected');
      }
      final label = result.preferred.toString();
      if (label != saved()) await persist(label);
      return result;
    } catch (_) {
      if (old != choice) await apply(old);
      rethrow;
    }
  });
}
