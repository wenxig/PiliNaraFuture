import 'package:pilinarafuture/models_new/space/space/top.dart';

class CollectionTopSimple {
  final List<TopImage> images;
  final bool isPublic;
  final int orderType;

  CollectionTopSimple.fromJson(Map<String, dynamic> json)
    : images = TopImage.parseList(switch (json['top']) {
        {'result': final result} => result,
        _ => null,
      }),
      isPublic = switch (json['preference']) {
        {'collection_public': true} => true,
        _ => false,
      },
      orderType = switch (json['preference']) {
        {'order_type': int order} => order,
        _ => 0,
      };
}
