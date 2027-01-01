import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models/dynamics/up_item.dart';
import 'package:pilinarafuture/models_new/follow/list.dart';
import 'package:pilinarafuture/utils/parse_int.dart';

export 'package:pilinarafuture/models/dynamics/up_item.dart';

class FollowUpModel {
  LiveUsers? liveUsers;
  List<UpItem>? upList;
  bool? hasMore;
  String? offset;

  void addAllUpList(List<UpItem> newList) {
    if (upList != null) {
      upList!.addAll(newList);
    } else {
      upList = newList;
    }
  }

  factory FollowUpModel.fromJson(Map<String, dynamic> json) {
    final model = FollowUpModel.fromUpList(
      json['up_list'] as Map<String, dynamic>?,
    );
    final liveUsers = json['live_users'];
    if (liveUsers != null) {
      model.liveUsers = LiveUsers.fromJson(liveUsers as Map<String, dynamic>);
    }
    return model;
  }

  FollowUpModel.fromUpList(Map<String, dynamic>? json) {
    if (json != null) {
      upList = json.objects('items', UpItem.fromJson);
      hasMore = json['has_more'] as bool?;
      offset = json['offset'] as String?;
    }
  }

  FollowUpModel.fromFollowList(Map<String, dynamic> json) {
    upList = json.objects('list', FollowItemModel.fromJson);
  }
}

class LiveUsers {
  LiveUsers({
    this.count,
    this.group,
    this.items,
  });

  int? count;
  String? group;
  List<LiveUserItem>? items;

  LiveUsers.fromJson(Map<String, dynamic> json) {
    count = safeToInt(json['count']) ?? 0;
    group = json['group'] as String?;
    items = json.objects('items', LiveUserItem.fromJson);
  }
}

class LiveUserItem extends UpItem {
  bool? isReserveRecall;
  String? jumpUrl;
  int? roomId;
  String? title;

  LiveUserItem.fromJson(Map<String, dynamic> json) : super.fromJson(json) {
    isReserveRecall = json['is_reserve_recall'] as bool?;
    jumpUrl = json['jump_url'] as String?;
    roomId = safeToInt(json['room_id']);
    title = json['title'] as String?;
  }
}
