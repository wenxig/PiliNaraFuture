typedef MediaRange = ({double start, double end});

/// The player and segment services both use seconds with millisecond precision.
extension MediaBounds on MediaRange {
  MediaRange change({
    required bool first,
    required double time,
    bool point = false,
  }) => (start: first ? time : start, end: !first || point ? time : end);

  static double? parseTime(String value, {required double duration}) {
    var total = 0.0;
    for (final part in value.trim().split(':')) {
      final number = double.tryParse(part);
      if (number == null || !number.isFinite || number < 0) return null;
      total = total * 60 + number;
    }
    return total.isFinite && total <= duration ? total : null;
  }

  static String label(double seconds) {
    final millis = (seconds * 1000).round();
    if (millis == 0) return '00:00';
    String pad(int n) => n.toString().padLeft(2, '0');
    final hours = millis ~/ 3600000;
    final minutes = millis ~/ 60000 % 60;
    final whole = millis ~/ 1000 % 60;
    final ms = (millis % 1000).toString().padLeft(3, '0');
    final prefix = hours == 0 ? '' : '${pad(hours)}:';
    return '$prefix${pad(minutes)}:${pad(whole)}.$ms';
  }
}
