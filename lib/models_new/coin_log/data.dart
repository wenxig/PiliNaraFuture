import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/coin_log/list.dart';

class CoinLogData {
  CoinLogData({this.list});

  List<CoinLogItem>? list;

  factory CoinLogData.fromJson(Map<String, dynamic> json) => CoinLogData(
    list: json.objects('list', CoinLogItem.fromJson),
  );
}
