import 'package:pilinarafuture/utils/parse_string.dart';

class DanmakuBlockDataModel {
  late List<SimpleRule> rule;
  late List<SimpleRule> rule1;
  late List<SimpleRule> rule2;
  String? toast;
  int? valid;
  int? ver;

  DanmakuBlockDataModel.fromJson(Map<String, dynamic> json) {
    rule = <SimpleRule>[];
    rule1 = <SimpleRule>[];
    rule2 = <SimpleRule>[];
    if (json['rule'] case List<dynamic> list) {
      for (final e in list) {
        SimpleRule item = SimpleRule.fromJson(e as Map<String, dynamic>);
        switch (item.type) {
          case 0:
            rule.add(item);
          case 1:
            rule1.add(item);
          case 2:
            rule2.add(item);
        }
      }
    }
    toast = nonNullOrEmptyString(json['toast'] as String?);
    valid = json['valid'] as int?;
    ver = json['ver'] as int?;
  }
}

class SimpleRule {
  late final int id;
  late final int type;
  late final String filter;

  SimpleRule.fromJson(Map<String, dynamic> json) {
    id = json['id'] as int;
    type = json['type'] as int;
    filter = json['filter'] as String;
  }
}
