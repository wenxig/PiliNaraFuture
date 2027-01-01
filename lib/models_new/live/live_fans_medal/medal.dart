class Medal {
  int intimacy;
  int nextIntimacy;

  int todayFeed;
  int dayLimit;

  int wearingStatus;

  Medal({
    required this.intimacy,
    required this.nextIntimacy,
    required this.todayFeed,
    required this.dayLimit,
    required this.wearingStatus,
  });

  factory Medal.fromJson(Map<String, dynamic> json) => Medal(
    intimacy: json['intimacy'] as int? ?? 0,
    nextIntimacy: json['next_intimacy'] as int? ?? 0,
    todayFeed: json['today_feed'] as int? ?? 0,
    dayLimit: json['day_limit'] as int? ?? 0,
    wearingStatus: json['wearing_status'] as int? ?? 0,
  );
}
