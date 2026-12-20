extension FnvHashExt on String {
  /// FNV-1a 64bit hash algorithm optimized for Dart Strings
  BigInt get fnvHash {
    var hash = BigInt.parse('cbf29ce484222325', radix: 16);
    final prime = BigInt.from(0x100000001b3);

    var i = 0;
    while (i < length) {
      final codeUnit = codeUnitAt(i++);
      hash ^= BigInt.from(codeUnit >> 8);
      hash = (hash * prime).toUnsigned(64);
      hash ^= BigInt.from(codeUnit & 0xFF);
      hash = (hash * prime).toUnsigned(64);
    }

    return hash.toSigned(64);
  }

  String get fnvHashStr => fnvHash.toRadixString(16);

  String get fileExtension {
    int slash = -1;
    int dot = -1;
    int qMarkNSharp = length;

    loop:
    for (int i = qMarkNSharp - 1; i >= 0; i--) {
      switch (codeUnitAt(i)) {
        case 0x2F: // '/'
          slash = i;
          break loop;
        case 0x2E: // '.'
          if (dot == -1) dot = i;
          break;
        case 0x23: // '#'
        case 0x3F: // '?'
          qMarkNSharp = i;
          if (dot > qMarkNSharp) dot = -1;
          break;
      }
    }

    if (slash != -1 && dot > slash + 1 && dot + 1 < qMarkNSharp) {
      return substring(dot, qMarkNSharp);
    }
    return '.file';
  }
}
