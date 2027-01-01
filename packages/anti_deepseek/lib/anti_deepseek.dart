import 'dart:convert';
import 'dart:ffi';

import 'package:anti_deepseek/src/runtime.dart';
import 'package:ffi/ffi.dart';

@Native<
  Int32 Function(
    Pointer<Void>,
    Uint8,
    Pointer<Utf8>,
    Pointer<Utf8>,
    Bool,
    Pointer<Pointer<Void>>,
  )
>(symbol: 'pili_review_open')
external int _open(
  Pointer<Void> runtime,
  int kind,
  Pointer<Utf8> graph,
  Pointer<Utf8> sidecar,
  bool validate,
  Pointer<Pointer<Void>> result,
);

@Native<Pointer<Utf8> Function(Pointer<Void>, Pointer<Utf8>, Pointer<Utf8>)>(
  symbol: 'pili_review_predict',
)
external Pointer<Utf8> _predict(
  Pointer<Void> handle,
  Pointer<Utf8> input,
  Pointer<Utf8> sender,
);

@Native<Void Function(Pointer<Utf8>)>(symbol: 'pili_review_free')
external void _free(Pointer<Utf8> string);

@Native<Void Function(Pointer<Void>)>(symbol: 'pili_review_close')
external void _close(Pointer<Void> handle);

enum ModelKind {
  text(1),
  username(2),
  image(3);

  const ModelKind(this.value);
  final int value;
}

/// Owned by one worker isolate. Never cross an isolate boundary with a
/// handle. The finalizer also covers a worker terminated by its watchdog.
final class LocalDetector implements Finalizable {
  LocalDetector._(this._handle) {
    _finalizer.attach(this, _handle, detach: this);
  }

  factory LocalDetector(
    ModelKind kind,
    String graph, {
    String? sidecar,
    bool validate = false,
  }) => using((arena) {
    final out = arena<Pointer<Void>>();
    final status = _open(
      ortApiBase(),
      kind.value,
      graph.toNativeUtf8(allocator: arena),
      (sidecar ?? '').toNativeUtf8(allocator: arena),
      validate,
      out,
    );
    if (status == 1) throw UnsupportedError('Inference runtime unavailable');
    if (status != 0 || out.value == nullptr) {
      throw const FormatException('Incompatible model');
    }
    return LocalDetector._(out.value);
  });

  static final _finalizer = NativeFinalizer(Native.addressOf(_close));
  Pointer<Void> _handle;

  Map<String, dynamic> predict(String value, {String? sender}) =>
      using((arena) {
        if (_handle == nullptr) throw StateError('Closed detector');
        Pointer<Utf8> input(String text) =>
            text.replaceAll('\u0000', ' ').toNativeUtf8(allocator: arena);
        final data = _predict(_handle, input(value), input(sender ?? ''));
        if (data == nullptr) {
          throw const FormatException('Invalid inference result');
        }
        try {
          return jsonDecode(data.toDartString()) as Map<String, dynamic>;
        } finally {
          _free(data);
        }
      });

  void close() {
    if (_handle == nullptr) return;
    _finalizer.detach(this);
    _close(_handle);
    _handle = nullptr;
  }
}
