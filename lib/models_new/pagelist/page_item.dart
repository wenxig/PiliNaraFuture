import 'package:pilinarafuture/models_new/video/video_detail/dimension.dart';

class PageItem {
  int cid;
  // String? title;
  Dimension? dimension;

  PageItem.fromJson(Map<String, dynamic> json)
    : cid = json['cid'],
      dimension = json['dimension'] == null
          ? null
          : Dimension.fromJson(json['dimension']);
}
