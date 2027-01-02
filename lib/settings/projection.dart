import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'package:pilinarafuture/runtime/feature_scope.dart';
import 'package:pilinarafuture/settings/settings.dart';

/// Watch a group of settings once for a subtree. Children opt into this
/// projection through FeatureScope, including routes that remain mounted.
final class SettingsProjection<T extends Object> extends StatefulWidget {
  const SettingsProjection({
    required this.keys,
    required this.read,
    required this.child,
    super.key,
  });

  /// A stable tear-off avoids a new subscription when a parent rebuilds.
  factory SettingsProjection.field(
    ReadKey<T> field, {
    required Widget Function(BuildContext, T) builder,
    Key? key,
  }) => SettingsProjection<T>.builder(
    key: key,
    keys: [field],
    read: field.readFrom,
    builder: builder,
  );

  /// A single consumer can read the projection without declaring a widget
  /// type of its own. Subtrees can continue to share the default constructor.
  factory SettingsProjection.builder({
    required List<PreferenceKey<Object?>> keys,
    required T Function(Settings) read,
    required Widget Function(BuildContext, T) builder,
    Key? key,
  }) => SettingsProjection<T>(
    key: key,
    keys: keys,
    read: read,
    child: Builder(
      builder: (context) => builder(context, context.watchFeature<T>()),
    ),
  );

  final List<PreferenceKey<Object?>> keys;
  final T Function(Settings) read;
  final Widget child;

  @override
  State<SettingsProjection<T>> createState() => _ProjectionState<T>();
}

class _ProjectionState<T extends Object> extends State<SettingsProjection<T>> {
  late T _value;
  late VoidCallback _stop;

  void _subscribe() {
    _value = widget.read(prefs);
    _stop = prefs.observe({for (final key in widget.keys) key: _sync});
  }

  void _sync() {
    final current = widget.read(prefs);
    if (current != _value) setState(() => _value = current);
  }

  @override
  void initState() {
    super.initState();
    _subscribe();
  }

  @override
  void didUpdateWidget(SettingsProjection<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!listEquals(oldWidget.keys, widget.keys) ||
        oldWidget.read != widget.read) {
      _stop();
      _subscribe();
    }
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      FeatureScope<T>(value: _value, child: widget.child);
}
