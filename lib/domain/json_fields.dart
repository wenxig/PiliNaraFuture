/// Optional JSON children and arrays have identical semantics across the wire
/// models. Absence and explicit null are allowed. A present value of the wrong
/// shape is a protocol failure, not an empty model or a partially read list.
extension JsonFields on Map<String, dynamic> {
  T? object<T>(String key, T Function(Map<String, dynamic>) decode) {
    final Object? raw = this[key];
    return raw == null ? null : decode(_record(raw));
  }

  List<T>? objects<T>(String key, T Function(Map<String, dynamic>) decode) {
    final Object? raw = this[key];
    if (raw == null) return null;
    if (raw is! List<Object?>) throw const FormatException('Expected an array');
    return [for (final value in raw) decode(_record(value))];
  }

  static Map<String, dynamic> _record(Object? value) {
    if (value is Map<String, dynamic>) return value;
    // Do not embed the value in errors. HTTP and cache payloads can be private.
    throw const FormatException('Expected an object');
  }
}
