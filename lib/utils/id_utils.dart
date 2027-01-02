// ignore_for_file: constant_identifier_names, non_constant_identifier_names

import 'package:collection/collection.dart';

abstract final class IdUtils {
  static const XOR_CODE = 23442827791579;
  static const MASK_CODE = 2251799813685247;
  static const MAX_AID = 2251799813685248;
  static const BASE = 58;

  static const data =
      'FcwAPNKTMug3GV5Lj7EJnHpWsx4tb8haYeviqBz6rkCy12mUSDQX9RdoZf';
  static final invData = {for (final (i, c) in data.codeUnits.indexed) c: i};

  static final bvRegex = RegExp(r'bv1[0-9a-zA-Z]{9}', caseSensitive: false);
  static final bvRegexExact = RegExp(
    r'^bv1[0-9a-zA-Z]{9}$',
    caseSensitive: false,
  );
  static final avRegex = RegExp(r'av(\d+)', caseSensitive: false);
  static final avRegexExact = RegExp(r'^av(\d+)$', caseSensitive: false);
  static final digitOnlyRegExp = RegExp(r'^\d+$');

  // JS bitwise operators truncate operands to 32 bits. Both halves of a
  // 51-bit aid fit exactly, including when compiled to JavaScript.
  static int _xorAid(int value) {
    const unit = 1 << 26;
    final high = (value ~/ unit) ^ (XOR_CODE ~/ unit);
    final low = (value % unit) ^ (XOR_CODE % unit);
    return high * unit + low;
  }

  /// av转bv
  static String av2bv(int aid) {
    final bytes = ['B', 'V', '1', '0', '0', '0', '0', '0', '0', '0', '0', '0'];
    int bvIndex = bytes.length - 1;
    int tmp = MAX_AID + _xorAid(aid % MAX_AID);
    while (tmp > 0) {
      bytes[bvIndex--] = data[tmp % BASE];
      tmp ~/= BASE;
    }

    bytes
      ..swap(3, 9)
      ..swap(4, 7);

    return bytes.join();
  }

  static int? tryBv2av(String? value) {
    if (value == null || !bvRegexExact.hasMatch(value)) return null;
    for (var i = 3; i < value.length; i++) {
      if (!invData.containsKey(value.codeUnitAt(i))) return null;
    }
    return bv2av(value);
  }

  /// bv转av
  static int bv2av(String bvid) {
    final bvidArr = bvid.codeUnits.sublist(3)
      ..swap(0, 6)
      ..swap(1, 4);

    final tmp = bvidArr.fold(0, (pre, char) => pre * BASE + invData[char]!);
    return _xorAid(tmp % MAX_AID);
  }

  // 匹配
  static AvBvRes matchAvorBv({String? input}) {
    if (input == null || input.isEmpty) {
      return const (av: null, bv: null);
    }
    String? bvid = bvRegex.firstMatch(input)?.group(0);

    late String? aid = avRegex.firstMatch(input)?.group(1);

    if (bvid != null) {
      return (av: null, bv: bvid);
    } else if (aid != null) {
      return (av: int.parse(aid), bv: null);
    }
    return const (av: null, bv: null);
  }
}

typedef AvBvRes = ({int? av, String? bv});

extension AvBvExt on AvBvRes {
  bool get isNotEmpty => this != const (av: null, bv: null);
}
