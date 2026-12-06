import 'package:pilinarafuture/models_new/live/live_contribution_rank/item.dart';

class LiveContributionRankData {
  List<LiveContributionRankItem>? item;

  LiveContributionRankData.fromJson(Map<String, dynamic> json)
    : item = (json['item'] as List<dynamic>?)
          ?.map(
            (e) => LiveContributionRankItem.fromJson(e as Map<String, dynamic>),
          )
          .toList();
}
