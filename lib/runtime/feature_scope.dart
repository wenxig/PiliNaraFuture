import 'package:flutter/widgets.dart';

/// Exposes an existing feature or session to one subtree. The creator owns
/// its lifetime. Lookups never construct, register or release instances.
final class FeatureScope<T extends Object> extends InheritedWidget {
  const FeatureScope({super.key, required this.value, required super.child});
  final T value;

  @override
  bool updateShouldNotify(FeatureScope<T> oldWidget) =>
      !identical(value, oldWidget.value);
}

extension FeatureAccess on BuildContext {
  /// One-time lookup, safe during initState. Capture the result before await.
  T? maybeReadFeature<T extends Object>() =>
      getInheritedWidgetOfExactType<FeatureScope<T>>()?.value;

  T readFeature<T extends Object>() => maybeReadFeature<T>() ?? _missing<T>();

  /// React only to session replacement. Use signals for its individual fields.
  T? maybeWatchFeature<T extends Object>() =>
      dependOnInheritedWidgetOfExactType<FeatureScope<T>>()?.value;

  T watchFeature<T extends Object>() => maybeWatchFeature<T>() ?? _missing<T>();

  Never _missing<T>() =>
      throw FlutterError('No FeatureScope<$T> above $widget');
}
