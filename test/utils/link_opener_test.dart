import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/utils/link_opener.dart';

void main() {
  test('external links preserve selected schemes and complete protocol-relative addresses', () {
    expect(
      LinkOpener.normalize(' //www.bilibili.com/space?a=1 '),
      'https://www.bilibili.com/space?a=1',
    );
    expect(
      LinkOpener.normalize('example.org/#intro'),
      'https://example.org/#intro',
    );
    expect(LinkOpener.normalize('bilibili://video/42'), 'bilibili://video/42');
    expect(
      LinkOpener.normalize('http://127.0.0.1:8080/a'),
      'http://127.0.0.1:8080/a',
    );
  });
}
