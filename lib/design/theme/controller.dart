import 'package:flex_seed_scheme/flex_seed_scheme.dart';
import 'package:flutter/foundation.dart' show PlatformDispatcher;
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/design/theme/style.dart';
import 'package:pilinarafuture/utils/extension/theme_ext.dart';

typedef SchemePair = ({ColorScheme light, ColorScheme dark});
typedef SystemPalette = SchemePair Function(FlexSchemeVariant variant);
typedef ThemePreferences = ({
  ThemeStyle style,
  ThemeMode mode,
  Color seed,
  FlexSchemeVariant variant,
  bool dynamicColor,
});

SchemePair seedSchemes(Color seed, FlexSchemeVariant variant) => (
  light: seed.asColorSchemeSeed(variant, .light),
  dark: seed.asColorSchemeSeed(variant, .dark),
);

/// Light and dark themes always come from the same preference snapshot.
/// Switching brightness alone does not recreate either theme.
final class ThemeController extends ChangeNotifier {
  ThemeController({required this.read, required this.loadSystemPalette});

  final ThemePreferences Function() read;
  final Future<SystemPalette?> Function() loadSystemPalette;

  SystemPalette? _system;
  Future<bool>? _loading;
  late (ThemeData, ThemeData, ThemeMode) _state = _build(read());

  ThemeMode get mode => _state.$3;
  ThemeData get lightTheme => _state.$1;
  ThemeData get darkTheme => _state.$2;
  bool get isDarkMode => switch (mode) {
    .system => PlatformDispatcher.instance.platformBrightness == .dark,
    .light => false,
    .dark => true,
  };
  ThemeData get theme => isDarkMode ? darkTheme : lightTheme;

  set mode(ThemeMode next) {
    if (mode == next) return;
    _state = (lightTheme, darkTheme, next);
    notifyListeners();
  }

  /// Concurrent settings requests share one platform query. A failed or
  /// unavailable palette is retried on the next explicit request.
  Future<bool> prepareSystemPalette() {
    if (_system != null) return Future.value(true);
    return _loading ??= Future.sync(loadSystemPalette)
        .then((source) {
          _system = source;
          return source != null;
        })
        .whenComplete(() => _loading = null);
  }

  (ThemeData, ThemeData, ThemeMode) _build(ThemePreferences options) {
    final system = options.dynamicColor ? _system : null;
    final colors =
        system?.call(options.variant) ??
        seedSchemes(options.seed, options.variant);
    return (
      options.style.build(colors.light),
      options.style.build(colors.dark),
      options.mode,
    );
  }

  void refresh() {
    _state = _build(read());
    notifyListeners();
  }
}
