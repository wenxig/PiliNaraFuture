import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_contribution_rank/item.dart';

class LiveContributionRankData {
  List<LiveContributionRankItem>? item;

  LiveContributionRankData.fromJson(Map<String, dynamic> json)
    : item = json.objects('item', LiveContributionRankItem.fromJson);
}
