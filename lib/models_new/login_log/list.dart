class LoginLogItem {
  final String ip;
  final String timeAt;
  final String geo;

  const LoginLogItem({
    required this.ip,
    required this.timeAt,
    required this.geo,
  });

  factory LoginLogItem.fromJson(Map<String, dynamic> json) => LoginLogItem(
    ip: json['ip'] as String? ?? '',
    timeAt: json['time_at'] as String? ?? '',
    geo: json['geo'] as String? ?? '',
  );
}
