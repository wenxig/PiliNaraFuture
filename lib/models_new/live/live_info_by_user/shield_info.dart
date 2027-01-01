import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_info_by_user/shield_user_list.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';

class ShieldInfo {
  List<ShieldUserList>? shieldUserList;
  List<String>? keywordList;

  ShieldInfo({
    this.shieldUserList,
    this.keywordList,
  });

  factory ShieldInfo.fromJson(Map<String, dynamic> json) => ShieldInfo(
    shieldUserList: json.objects('shield_user_list', ShieldUserList.fromJson),
    keywordList: (json['keyword_list'] as List?)?.fromCast(),
  );
}
