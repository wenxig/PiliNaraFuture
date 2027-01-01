import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/follow/list.dart';

class FollowData {
  List<FollowItemModel>? list;
  int? total;

  FollowData({required this.list, this.total});

  factory FollowData.fromJson(Map<String, dynamic> json) => FollowData(
    list: json.objects('list', FollowItemModel.fromJson),
    total: json['total'] as int?,
  );
}
