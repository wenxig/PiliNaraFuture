import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/video/video_detail/dimension.dart';

class PageItem {
  int cid;
  // String? title;
  Dimension? dimension;

  PageItem.fromJson(Map<String, dynamic> json)
    : cid = json['cid'] as int,
      dimension = json.object('dimension', Dimension.fromJson);
}
