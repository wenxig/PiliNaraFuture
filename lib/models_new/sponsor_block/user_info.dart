final class UserInfo {
  final int viewCount;
  final double minutesSaved;
  final int segmentCount;

  const UserInfo({
    required this.viewCount,
    required this.minutesSaved,
    required this.segmentCount,
  });

  static UserInfo? tryParse(Object? data) {
    if (data
        case {
          'viewCount': final int views,
          'minutesSaved': final num minutes,
          'segmentCount': final int segments,
        }
        when views >= 0 && segments >= 0 && minutes.isFinite && minutes >= 0) {
      return UserInfo(
        viewCount: views,
        minutesSaved: minutes.toDouble(),
        segmentCount: segments,
      );
    }
    return null;
  }
}
