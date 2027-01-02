import '../tool/check_architecture.dart';
import '../tool/contracts/api.dart';

import 'package:flutter_test/flutter_test.dart';

const _manifest = [
  'parts\tGET\thttps://api.bilibili.com/x/player/pagelist\t416378334e0',
  'card\tGET\thttps://api.live.bilibili.com/xlive/test?type=1\tlegacy',
  'ack\tPOST\thttps://api.bilibili.com/x/submit\tlegacy',
];
const _api = r"""
abstract final class Api {
  static const parts='/x/player/pagelist';
  static const _prefix='${HttpString.base}/xlive';
  static const card='$_prefix/test?type=1';
  static const ack='/x/submit';
}
""";

Iterable<String> _check(
  String callers, {
  String api = _api,
  String base = 'api.live.bilibili.com',
}) {
  final audit = ApiAudit(_manifest);
  Source('caller.dart', callers, audit: audit);
  Source('http/api.dart', api, audit: audit);
  Source('http/constants.dart', """
 abstract final class HttpString {
  static const apiBaseUrl='https://api.bilibili.com';
  static const base='https://$base';
 }
 """, audit: audit);
  return audit.violations;
}

void main() {
  test('detects an interpolated service origin but allows query values and external origins', () {
    expect(
      _check(r"""
      void f(){
        client.get('${HttpString.apiBaseUrl}/x/member/$id');
        client.get('/x/outlier');
        client.get('${Api.parts}?redirect=${HttpString.apiBaseUrl}');
        client.get('https://media.example.test/${HttpString.base}');
      }
    """),
      [contains('declare Bilibili'), contains('declare Bilibili')],
    );
  });

  test(
    'combines hosts, private constants, query strings and conditional calls',
    () {
      expect(
        _check(r"""
     void f(){
       client.get(choose?Api.card:Api.parts);
       client.post<Map>(Api.ack);
       client.get('${Api.parts}?q=$value');
       // client.post(Api.parts);
     }
   """),
        isEmpty,
      );
      expect(_check('', base: 'wrong.bilibili.com'), [contains('Api.card')]);
      expect(_check('', api: _api.replaceFirst('type=1', 'type=2')), [
        contains('Api.card'),
      ]);
      expect(_check('', api: _api.replaceFirst('/x/submit', '/x/read')), [
        contains('Api.ack'),
      ]);
    },
  );

  test(
    'flags new addresses, missing declarations and changed request methods',
    () {
      expect(
        _check('', api: _api.replaceFirst('const parts', 'const video')),
        unorderedEquals([contains('Api.video'), contains('Api.parts')]),
      );
      expect(
        _check(r"""
   void f(){
     client.get(choose?Api.ack:Api.parts);
     client.post('${Api.parts}?q=$value');
     client.post('/x/member/$key');
     client.get('https://api.bilibili.com/anything');
     client.get('https://media.example.test/x/any');
   }
   """),
        unorderedEquals([
          contains('Api.ack uses GET'),
          contains('Api.parts uses POST'),
          contains('declare Bilibili'),
          contains('declare Bilibili'),
        ]),
      );
    },
  );
  test('the manifest fails closed on duplicate or malformed references', () {
    for (final manifest in [
      [..._manifest, _manifest.first],
      [_manifest.first.replaceFirst('416378334e0', 'README.md')],
      [_manifest.first.replaceFirst('https:', 'http:')],
      [
        _manifest.first.replaceFirst(
          'api.bilibili.com',
          'bilibili.com.invalid',
        ),
      ],
      [_manifest.first.replaceFirst('GET', '')],
      [_manifest.first.replaceFirst('parts\t', '')],
    ]) {
      expect(() => ApiAudit(manifest), throwsFormatException);
    }
  });
}
