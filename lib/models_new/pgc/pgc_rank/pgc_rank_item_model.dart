import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_rank/new_ep.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_rank/stat.dart';

class PgcRankItemModel {
  String? cover;
  NewEp? newEp;
  Stat? stat;
  String? title;
  String? url;

  PgcRankItemModel.fromJson(Map<String, dynamic> json)
    : cover = json['cover'] as String?,
      newEp = json.object('new_ep', NewEp.fromJson),
      stat = json.object('stat', Stat.fromJson),
      title = json['title'] as String?,
      url = json['url'] as String?;
}
