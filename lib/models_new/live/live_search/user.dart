import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/live/live_search/user_item.dart';

class User {
  List<LiveSearchUserItemModel>? list;
  int? totalUser;

  User({this.list, this.totalUser});

  factory User.fromJson(Map<String, dynamic> json) => User(
    list: json.objects('list', LiveSearchUserItemModel.fromJson),
    totalUser: json['total_user'] as int?,
  );
}
