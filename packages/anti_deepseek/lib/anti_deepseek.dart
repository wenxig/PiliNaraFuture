import 'dart:convert';
import 'dart:ffi';
import 'dart:io' show FileSystemException;
import 'dart:isolate';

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

@Native<Int32 Function(Pointer<Utf8>, Uint64, Pointer<Utf8>)>(
  symbol: 'pili_review_verify',
)
external int _verify(Pointer<Utf8> path, int size, Pointer<Utf8> expected);

/// Read the file on a worker without starting an inference session. A missing
/// or mismatched file can be downloaded again. I/O failures must be surfaced
/// as storage errors so an update cannot silently replace an unreadable file.
Future<bool> verifyReviewFile(String path, int size, String expected) async {
  if (size <= 0 ||
      expected.length != 64 ||
      path.contains('\x00') ||
      expected.contains('\x00')) {
    return false;
  }
  final status = await Isolate.run(
    () => using(
      (arena) => _verify(
        path.toNativeUtf8(allocator: arena),
        size,
        expected.toNativeUtf8(allocator: arena),
      ),
    ),
  );
  return switch (status) {
    1 => true,
    0 => false,
    _ => throw const FileSystemException('Cannot read model'),
  };
}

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
