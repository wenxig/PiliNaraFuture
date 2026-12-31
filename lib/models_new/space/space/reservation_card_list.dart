import 'package:pilinarafuture/utils/parse_string.dart';

class ReservationCardItem {
  final int? sid;
  final String? name;
  final int total;
  final bool isFollow;
  final int? livePlanStartTime;
  final String? descText1;
  final String? dynamicId;
  final LotteryPrizeInfo? lotteryPrizeInfo;

  ReservationCardItem.fromJson(Map<String, dynamic> json)
    : sid = json['sid'] as int?,
      name = json['name'] as String?,
      total = json['total'] ?? 0,
      isFollow = json['is_follow'] == 1,
      livePlanStartTime = json['live_plan_start_time'] as int?,
      descText1 = nonNullOrEmptyString(json['desc_text_1']?['text']),
      dynamicId = json['dynamic_id'] as String?,
      lotteryPrizeInfo = json['lottery_prize_info'] == null
          ? null
          : LotteryPrizeInfo.fromJson(
              json['lottery_prize_info'] as Map<String, dynamic>,
            );
}

class LotteryPrizeInfo {
  final String? text;
  final String? jumpUrl;

  LotteryPrizeInfo({this.text, this.jumpUrl});

  factory LotteryPrizeInfo.fromJson(Map<String, dynamic> json) {
    return LotteryPrizeInfo(
      text: json['text'] as String?,
      jumpUrl: json['jump_url'] as String?,
    );
  }
}
