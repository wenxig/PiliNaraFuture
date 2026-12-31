import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// One instance per owner. A model never looks up, replaces or revives another
/// instance. Longer-lived data (e.g. playback) belongs to a separate session.
abstract class ViewModel {
  bool _started = false;
  bool _disposed = false;
  bool get disposed => _disposed;

  @nonVirtual
  void start() {
    if (_started || _disposed) {
      throw StateError('A view model can only be started once.');
    }
    _started = true;
    try {
      initialize();
    } catch (_) {
      _releaseSafely();
      rethrow;
    }
  }

  @protected
  @mustCallSuper
  void initialize() {}

  @nonVirtual
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    if (_started) release();
  }

  @protected
  @mustCallSuper
  void release() {}

  void _releaseSafely() {
    try {
      dispose();
    } catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'view model',
          context: ErrorDescription('while releasing $runtimeType'),
        ),
      );
    }
  }
}

/// Create models once in initState or a late final field. Apply after any
/// TickerProvider mixin so animation controllers stop before their provider.
mixin ModelOwner<W extends StatefulWidget> on State<W> {
  final _models = <ViewModel>[];
  bool _closing = false;

  @protected
  M own<M extends ViewModel>(M model) {
    if (!mounted || _closing) {
      throw StateError('Cannot attach a model to a detached view.');
    }
    model.start();
    _models.add(model);
    return model;
  }

  @override
  void dispose() {
    _closing = true;
    for (final model in _models.reversed) {
      model._releaseSafely();
    }
    _models.clear();
    super.dispose();
  }
}
