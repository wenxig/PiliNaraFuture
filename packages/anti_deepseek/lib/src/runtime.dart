import 'dart:ffi';

/// Resolved by the SDK from the target-specific ONNX Runtime code asset.
@Native<Pointer<Void> Function()>(symbol: 'OrtGetApiBase')
external Pointer<Void> ortApiBase();
