import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/msg/msg_like/latest.dart';
import 'package:pilinarafuture/models_new/msg/msg_like/total.dart';

class MsgLikeData {
  Latest? latest;
  Total? total;

  MsgLikeData.fromJson(Map<String, dynamic> json)
    : latest = json.object('latest', Latest.fromJson),
      total = json.object('total', Total.fromJson);
}
