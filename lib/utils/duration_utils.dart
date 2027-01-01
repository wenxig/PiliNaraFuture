abstract final class DurationUtils {
  static String formatDuration(num? seconds) {
    if (seconds == null || seconds == 0) {
      return '00:00';
    }
    int h = seconds ~/ 3600;
    seconds %= 3600;
    int m = seconds ~/ 60;
    seconds %= 60;
    String sms = seconds is double
        ? seconds.toStringAsFixed(3).padLeft(6, '0')
        : seconds.toString().padLeft(2, '0');
    return h == 0
        ? "${m.toString().padLeft(2, '0')}:$sms"
        : "${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}:$sms";
  }

  static final _splitRegex = RegExp(r'[:：]');

  /// Keep invalid or overflowing time codes as ordinary selectable text.
  static Duration? tryTimestamp(String text) {
    // All supported platforms must represent the result in microseconds.
    const maxSeconds = 9007199254740991 ~/ Duration.microsecondsPerSecond;
    var seconds = 0;
    for (final field in text.split(_splitRegex)) {
      final value = int.tryParse(field, radix: 10);
      if (value == null || value < 0 || value > maxSeconds - seconds * 60) {
        return null;
      }
      seconds = seconds * 60 + value;
    }
    return Duration(seconds: seconds);
  }

  static int parseDuration(String? data) {
    if (data == null || data.isEmpty) {
      return 0;
    }
    final value = tryTimestamp(data);
    if (value == null) throw FormatException('Invalid duration', data);
    return value.inSeconds;
  }

  static String formatDurationBetween(int startMillis, int endMillis) =>
      formatTimeDuration(Duration(milliseconds: endMillis - startMillis));

  static String formatTimeDuration(Duration duration) {
    final inDays = duration.inDays;
    final daysLeft = inDays % 365;
    final years = inDays ~/ 365;
    final months = daysLeft ~/ 30;
    final days = daysLeft % 30;
    final hours = duration.inHours % 24;
    final minutes = duration.inMinutes % 60;

    final format = StringBuffer();

    if (years > 0) format.write('$years年');
    if (months > 0) format.write('$months月');
    if (days > 0) format.write('$days天');
    if (hours > 0) format.write('$hours小时');
    if (minutes > 0) format.write('$minutes分钟');

    return format.toString();
  }
}
