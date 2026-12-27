import 'package:pilinarafuture/i18n/strings.dart';
import 'package:intl/intl.dart' show DateFormat;

abstract final class DateFormatUtils {
  static final shortFormat = DateFormat('MM-dd');
  static final longFormat = DateFormat('yyyy-MM-dd');
  static final _shortFormatD = DateFormat('MM-dd HH:mm');
  static final longFormatD = DateFormat('yyyy-MM-dd HH:mm');
  static final longFormatDs = DateFormat('yyyy-MM-dd HH:mm:ss');
  static final only0_9 = DateFormat('yyyyMMddHHmmss');

  static String dateFormat(
    int? time, {
    DateFormat? short,
    DateFormat? long,
    bool showYesterdayTime = true,
  }) {
    if (time == null || time == 0) {
      return '';
    }

    final now = DateTime.now();
    final date = DateTime.fromMillisecondsSinceEpoch(time * 1000);
    final diff = now.difference(date);

    final diffInMins = diff.inMinutes;
    if (diffInMins < 1) return tr('utils.date_utils.dateformat_de6785d9');
    if (diffInMins < 60) {
      return tr('utils.date_utils.dateformat_02ee880f', [diffInMins]);
    }

    final diffInHours = diff.inHours;
    if (diffInHours < 24) {
      return tr('utils.date_utils.dateformat_66e1a20d', [diffInHours]);
    }

    final today = DateTime(now.year, now.month, now.day);
    final dateDay = DateTime(date.year, date.month, date.day);
    final dayDiff = today.difference(dateDay).inDays;
    if (dayDiff == 1) {
      return showYesterdayTime
          ? tr('utils.date_utils.dateformat_108891d9', [
              _twoDigits(date.hour),
              _twoDigits(date.minute),
            ])
          : tr('utils.date_utils.dateformat_0c184871');
    }
    if (dayDiff < 4) {
      return tr('utils.date_utils.dateformat_fa5d15d5', [dayDiff]);
    }
    final DateFormat sdf = now.year == date.year
        ? short ?? shortFormat
        : long ?? longFormat;
    return sdf.format(date);
  }

  static String _twoDigits(int n) => n.toString().padLeft(2, '0');

  static String chatFormat(int? time, {bool isHistory = false}) {
    if (time == null || time == 0) {
      return '';
    }

    final now = DateTime.now();
    final date = DateTime.fromMillisecondsSinceEpoch(time * 1000);

    final today = DateTime(now.year, now.month, now.day);
    final dateDay = DateTime(date.year, date.month, date.day);
    if (today == dateDay) {
      return '${isHistory ? tr('utils.date_utils.chatformat_115d0f28') : ''}${_twoDigits(date.hour)}:${_twoDigits(date.minute)}';
    }
    final isYesterday = today.subtract(const Duration(days: 1)) == dateDay;
    if (isYesterday) {
      return tr('utils.date_utils.chatformat_108891d9', [
        _twoDigits(date.hour),
        _twoDigits(date.minute),
      ]);
    }
    if (isHistory) {
      final DateFormat sdf = now.year == date.year
          ? _shortFormatD
          : longFormatD;
      return sdf.format(date);
    }
    return longFormatD.format(date);
  }

  static String format(int? time, {DateFormat? format}) {
    if (time == null || time == 0) {
      return '';
    }
    final date = DateTime.fromMillisecondsSinceEpoch(time * 1000);
    return (format ?? longFormatD).format(date);
  }
}
