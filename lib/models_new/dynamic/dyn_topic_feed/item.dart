import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_topic_feed/fold_card_item.dart';

class TopicCardItem {
  FoldCardItem? foldCardItem;
  DynamicItemModel? dynamicCardItem;
  String? topicType;

  TopicCardItem.fromJson(Map<String, dynamic> json)
    : dynamicCardItem = json.object(
        'dynamic_card_item',
        DynamicItemModel.fromJson,
      ),
      foldCardItem = json.object('fold_card_item', FoldCardItem.fromJson),
      topicType = json['topic_type'] as String?;
}
