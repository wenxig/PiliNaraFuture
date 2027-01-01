import 'package:flutter/foundation.dart' show kDebugMode, debugPrint;

import 'package:pilinarafuture/domain/numbers.dart';

abstract final class NumUtils {
  static final _numRegExp = RegExp(r'([\d\.]+)([千万亿])?');

  static int _getUnit(String? unit) {
    switch (unit) {
      case '千':
        return 1000;
      case '万':
        return 10000;
      case '亿':
        return 100000000;
      default:
        return 1;
    }
  }

  static int parseNum(String numberStr) {
    if (numberStr == '-') return 0;
    try {
      final match = _numRegExp.firstMatch(numberStr)!;
      var number = double.parse(match.group(1)!);
      number *= _getUnit(match.group(2));
      return number.toInt();
    } catch (e) {
      if (kDebugMode) debugPrint('parse failed: "$numberStr" : $e');
      return 0;
    }
  }

  static String numFormat(Object? input) {
    if (input == null) return '0';
    final value = switch (input) {
      num n => n,
      String text => int.tryParse(text),
      _ => num.tryParse(input.toString()),
    };
    if (value == null) return input.toString();
    String format(int divisor, String unit) {
      final result = (value / divisor).toPrecision(1);
      final whole = result.toInt();
      return result == whole ? '$whole$unit' : '$result$unit';
    }

    if (value >= 100000000) return format(100000000, '亿');
    if (value >= 10000) return format(10000, '万');
    return value.toString();
  }

  static String formatPositiveDecimal(int number) {
    if (number < 1000) return number.toString();

    final numStr = number.toString();
    final length = numStr.length;
    final sb = StringBuffer();

    int firstLength = length % 3;
    if (firstLength == 0) firstLength = 3;

    sb.write(numStr.substring(0, firstLength));
    for (int i = firstLength; i < length; i += 3) {
      sb
        ..write(',')
        ..write(numStr.substring(i, i + 3));
    }

    return sb.toString();
  }
}
