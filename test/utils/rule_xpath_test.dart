import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/utils/rules/rule_xpath.dart';
import 'package:pilinarafuture/utils/rules/jsonpath_mini.dart';

void main() {
  test('按属性选择线路并在当前线路内提取名称和地址', () {
    final doc = RuleXPath.parseHtml(
      '<ul class="ad"><li>广告</li></ul>'
      '<ul class="road"><li><a href="/1">第一集</a></li></ul>',
    );
    final road = RuleXPath.elements(doc, "//ul[@class='road']").single;
    expect(RuleXPath.values(road, '//li/a'), ['/1']);
    expect(RuleXPath.values(road, './/li/a', link: false), ['第一集']);
    expect(RuleXPath.values(road, './/a/@href'), ['/1']);
  });

  test('JSONPath 支持带引号的字段和数组通配符', () {
    expect(
      MiniJsonPath.eval({
        'a.b': [1, 2],
      }, r"$['a.b'][*]"),
      [1, 2],
    );
  });
}
