import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/bubble/category_list.dart';

class Category {
  List<CategoryList>? categoryList;

  Category.fromJson(Map<String, dynamic> json)
    : categoryList = json.objects('category_list', CategoryList.fromJson);
}
