import 'package:pilinarafuture/models_new/msg/msg_like/latest.dart';
import 'package:pilinarafuture/models_new/msg/msg_like/total.dart';

class MsgLikeData {
  Latest? latest;
  Total? total;

  MsgLikeData.fromJson(Map<String, dynamic> json)
    : latest = json['latest'] == null
          ? null
          : Latest.fromJson(json['latest'] as Map<String, dynamic>),
      total = json['total'] == null
          ? null
          : Total.fromJson(json['total'] as Map<String, dynamic>);
}
