import 'dart:convert';
import 'dart:ffi';

import 'package:ffi/ffi.dart';

@Native<Pointer<Utf8> Function(Pointer<Utf8>)>(symbol: 'ad_text')
external Pointer<Utf8> _text(Pointer<Utf8> input);
@Native<Pointer<Utf8> Function(Pointer<Utf8>)>(symbol: 'ad_username')
external Pointer<Utf8> _username(Pointer<Utf8> input);
@Native<Void Function(Pointer<Utf8>)>(symbol: 'ad_string_free')
external void _free(Pointer<Utf8> value);
@Native<Pointer<Utf8> Function(Pointer<Utf8>, Pointer<Pointer<Void>>)>(
  symbol: 'ad_image_open',
)
external Pointer<Utf8> _open(Pointer<Utf8> path, Pointer<Pointer<Void>> handle);
@Native<Pointer<Utf8> Function(Pointer<Void>, Pointer<Utf8>)>(
  symbol: 'ad_image_predict',
)
external Pointer<Utf8> _image(Pointer<Void> handle, Pointer<Utf8> path);
@Native<Void Function(Pointer<Void>)>(symbol: 'ad_image_close')
external void _close(Pointer<Void> handle);

typedef Prediction = Map<String, dynamic>;

Prediction _call(String value, Pointer<Utf8> Function(Pointer<Utf8>) call) =>
    using((arena) {
      final input = value
          .replaceAll('\u0000', ' ')
          .toNativeUtf8(allocator: arena);
      final result = call(input);
      try {
        final data = jsonDecode(result.toDartString()) as Prediction;
        if (data['error'] case final String error) throw StateError(error);
        return data;
      } finally {
        _free(result);
      }
    });

Prediction predictText(String text) => _call(text, _text);
Prediction predictUsername(String name) => _call(name, _username);

class AvatarDetector {
  final Pointer<Void> _handle;
  AvatarDetector._(this._handle);
  factory AvatarDetector(String encoder) => using((arena) {
    final slot = arena<Pointer<Void>>();
    _call(encoder, (path) => _open(path, slot));
    return AvatarDetector._(slot.value);
  });
  Prediction predict(String path) => _call(path, (p) => _image(_handle, p));
  void close() => _close(_handle);
}
