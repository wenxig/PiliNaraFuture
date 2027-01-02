import 'package:pilinarafuture/domain/json_fields.dart';
import 'package:pilinarafuture/models_new/bubble/base_info.dart';
import 'package:pilinarafuture/models_new/bubble/category.dart';
import 'package:pilinarafuture/models_new/bubble/content.dart';
import 'package:pilinarafuture/models_new/bubble/sort_info.dart';

class BubbleData {
  BaseInfo? baseInfo;
  Content? content;
  Category? category;
  SortInfo? sortInfo;

  BubbleData.fromJson(Map<String, dynamic> json)
    : baseInfo = json.object('base_info', BaseInfo.fromJson),
      content = json.object('content', Content.fromJson),
      category = json.object('category', Category.fromJson),
      sortInfo = json.object('sort_info', SortInfo.fromJson);
}
