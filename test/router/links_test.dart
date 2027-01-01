import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/app/link_handler.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/router/links.dart';

final class _Links extends LinkNavigation {
  @override
  bool preferExternal = true;
  final attempts =
      <
        ({
          Uri uri,
          bool self,
          bool off,
          Map<String, String>? parameters,
          int? businessId,
          int? oid,
        })
      >[];
  final launched = <String>[];

  @override
  Future<bool> routeUri(
    Uri uri, {
    bool selfHandle = false,
    bool off = false,
    Map<String, String>? parameters,
    int? businessId,
    int? oid,
  }) {
    attempts.add((
      uri: uri,
      self: selfHandle,
      off: off,
      parameters: parameters,
      businessId: businessId,
      oid: oid,
    ));
    return Future.value(uri.scheme == 'bilibili');
  }

  @override
  Future<void> launch(String url) {
    launched.add(url);
    return Future.value();
  }

  @override
  void web(String url, {bool off = false}) =>
      fail('no embedded webview expected');
  @override
  Future<void> video(
    int? aid,
    String? bvid, {
    bool showDialog = true,
    bool off = false,
    int? progress,
    String? part,
    VideoReplyPreview? preview,
    Int64? rootRpId,
    Int64? secondRpId,
  }) => fail('no player expected');
}

void main() {
  test(
    'landing in the browser happens only for an unhandled request',
    () async {
      final links = _Links();
      await links.open('bilibili://root');
      await links.open('//example.org/a');
      await links.open('example.org/b', inApp: true, parameters: {'x': '1'});
      links.preferExternal = false;
      await links.open('https://example.org/c');
      expect(links.attempts.map((a) => a.uri.toString()), [
        'bilibili://root',
        'https://example.org/a',
        'https://example.org/b',
        'https://example.org/c',
      ]);
      expect(links.attempts.map((a) => a.self), [true, true, false, false]);
      expect(links.attempts[2].parameters, {'x': '1'});
      expect(links.launched, ['//example.org/a']);
    },
  );
  test(
    'route metadata survives normalization while malformed URLs are rejected',
    () async {
      final links = _Links();
      await links.routeUrl('example.org', off: true, businessId: 1, oid: 91);
      expect(links.attempts.single, (
        uri: Uri.https('example.org'),
        self: false,
        off: true,
        parameters: null,
        businessId: 1,
        oid: 91,
      ));
      expect(await links.routeUrl('https://[broken'), isFalse);
      expect(links.attempts, hasLength(1));
    },
  );
  test(
    'domain dispatch honors label boundaries even for a short link',
    () async {
      const handler = AppLinkHandler();
      for (final name in [
        'bilibili.com',
        'www.bilibili.com',
        'live.bilibili.com',
      ]) {
        expect(matchesHost(name, 'bilibili.com'), isTrue);
      }
      for (final name in [
        'unrelated-bilibili.com',
        'www.bilibili.com.example.org',
        'b23.tv.example.org',
        'xb23.tv',
      ]) {
        expect(
          await handler.routeUrl('https://$name/video/av123', selfHandle: true),
          isFalse,
        );
      }
      expect(
        await handler.routeUrl(
          'bilibili://live/9999999999999999999999999999999999999999999999999999999',
          selfHandle: true,
        ),
        isFalse,
      );
    },
  );
  test('start progress wins, danmaku has a bounded lead and fractional seconds are safe', () {
    expect(
      linkVideoProgress({
        'start_progress': '7',
        'dm_progress': '4000',
        't': '8',
      }),
      7,
    );
    expect(linkVideoProgress({'dm_progress': '100'}), 0);
    expect(linkVideoProgress({'dm_progress': '3700'}), 700);
    expect(linkVideoProgress({'t': '2.75'}), 2750);
    for (final value in ['invalid', 'NaN', 'Infinity', '1e999']) {
      expect(linkVideoProgress({'t': value}), isNull);
    }
  });
}
