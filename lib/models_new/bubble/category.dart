import 'package:pilinarafuture/models_new/bubble/category_list.dart';

class Category {
  List<CategoryList>? categoryList;

  Category.fromJson(Map<String, dynamic> json)
    : categoryList = (json['category_list'] as List<dynamic>?)
          ?.map((e) => CategoryList.fromJson(e as Map<String, dynamic>))
          .toList();
}
