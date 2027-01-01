import 'package:pilinarafuture/models_new/space/space/collection_top_simple.dart';

class SpaceImages {
  String? imgUrl;
  String? nightImgurl;
  CollectionTopSimple? collectionTopSimple;

  SpaceImages.fromJson(Map<String, dynamic> json)
    : imgUrl = json['imgUrl'] as String?,
      nightImgurl = json['night_imgurl'] as String?,
      collectionTopSimple = switch (json['collection_top_simple']) {
        final Map<String, dynamic> data => CollectionTopSimple.fromJson(data),
        _ => null,
      };
}
