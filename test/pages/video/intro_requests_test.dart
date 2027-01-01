import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/storage/boxes.dart';

class _Page extends Fake implements VideoDetailController {
  @override
  int sourceRevision = 0;
  @override
  final cid = signal(101);
  @override
  String get bvid => 'v1';
  @override
  int get aid => 1;
}

class _Intro extends UgcIntroController {
  _Intro(super.videoDetailCtr);
  @override
  bool get isShowOnlineTotal => true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final requests = StreamController<(RequestOptions, Completer<Object>)>();
  final seen = StreamIterator(requests.stream);
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox(
      'intro-requests',
      bytes: Uint8List(0),
    );
    biliHttp.api.interceptors
      ..clear()
      ..add(
        InterceptorsWrapper(
          onRequest: (options, handler) async {
            final data = Completer<Object>();
            requests.add((options, data));
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data: {'code': 0, 'data': await data.future},
              ),
            );
          },
        ),
      );
  });
  tearDownAll(() async {
    await seen.cancel();
    await requests.close();
    await networkSession.close();
    await Hive.close();
  });
  Future<Completer<Object>> next(String path) async {
    expect(await seen.moveNext(), isTrue);
    final (options, data) = seen.current;
    expect(options.path, path);
    return data;
  }

  test('only the last online reading may update the display, including after suspension', () async {
    final intro = _Intro(_Page());
    final a = intro.queryOnlineTotal();
    final first = await next(Api.onlineTotal);
    final b = intro.queryOnlineTotal();
    final second = await next(Api.onlineTotal);
    second.complete({'total': '20'});
    await b;
    first.complete({'total': '10'});
    await a;
    expect(intro.total.peek(), '20');
    final pending = intro.queryOnlineTotal();
    final third = await next(Api.onlineTotal);
    intro.cancelTimer();
    third.complete({'total': '30'});
    await pending;
    expect(intro.total.peek(), '20');
  });
  test('a previous part, a return to the same part and page disposal invalidate tag replies', () async {
    final page = _Page();
    final intro = _Intro(page);
    final pending = intro.queryVideoTags();
    final old = await next(Api.videoTags);
    page.cid.value = 102;
    page.sourceRevision++;
    page.cid.value = 101;
    page.sourceRevision++;
    old.complete([
      {'tag_name': 'wrong'},
    ]);
    await pending;
    expect(intro.videoTags.peek(), isNull);
    final fresh = intro.queryVideoTags();
    (await next(Api.videoTags)).complete([
      {'tag_name': 'right'},
    ]);
    await fresh;
    expect(intro.videoTags.peek()!.single.tagName, 'right');
    final late = intro.queryVideoTags();
    final data = await next(Api.videoTags);
    intro.dispose();
    data.complete([]);
    await late;
    expect(intro.videoTags.peek()!.single.tagName, 'right');
  });
}
