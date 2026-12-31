import 'package:pilinarafuture/http/fav.dart';

import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/init.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/http/reply.dart';
import 'package:pilinarafuture/features/video/data/parts.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;
  late Object body;
  final requests = <RequestOptions>[];
  setUpAll(() async {
    temp = await Directory.systemTemp.createTemp('feature-contract-');
    Hive.init(temp.path);
    localBoxes.setting = await Hive.openBox('setting');
    Request();
    Request.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          handler.resolve(Response(requestOptions: options, data: body));
        },
      ),
    );
  });
  setUp(requests.clear);
  tearDownAll(() async {
    Request.dio.close(force: true);
    await Hive.close();
    await temp.delete(recursive: true);
  });

  test(
    'both folder actions preserve the same form while seasons stay distinct',
    () async {
      body = {'code': 0};
      await FavHttp.cancelSub(id: 5, type: 11);
      await FavHttp.unfavFavFolder(5);
      expect(requests.map((o) => o.path), everyElement(Api.unfavFolder));
      expect(requests.first.data, requests.last.data);
      expect(requests.first.data['media_id'], 5);
      await FavHttp.cancelSub(id: 6, type: 1);
      expect(requests.last.path, Api.unfavSeason);
      expect(requests.last.data['season_id'], 6);
    },
  );
  test(
    'watch later preserves the request values and surfaces the real error',
    () async {
      body = {'code': 0};
      expect((await UserHttp.toViewLater(bvid: 'example')).isSuccess, isTrue);
      expect(requests.single.path, Api.toViewLater);
      expect(requests.single.data['bvid'], 'example');
      body = {'code': -101, 'message': 'expired'};
      expect(
        await UserHttp.toViewDel(aids: '2,5'),
        const Failure('expired', code: -101),
      );
      expect(requests.last.path, Api.toViewDel);
      expect(requests.last.data['resources'], '2,5');
    },
  );

  test('member reporting retains its distinct status protocol', () async {
    body = {'status': true};
    expect((await MemberHttp.reportMember(11, reasonV2: 3)).isSuccess, isTrue);
    expect(requests.single.data['reason_v2'], 3);
    body = {'status': false, 'code': 0};
    expect((await MemberHttp.reportMember(11)).isSuccess, isFalse);
  });

  test('reply settings return an optional message for the view', () async {
    Future<LoadingState<String?>> update() =>
        ReplyHttp.replySubjectModify(oid: 9, type: 11, action: 1);
    body = {
      'code': 0,
      'data': {'action_toast': 'saved'},
    };
    expect((await update()).data, 'saved');
    body = {'code': 0};
    expect((await update()).data, isNull);
    body = {'code': 403, 'message': 'denied'};
    expect(await update(), const Failure('denied', code: 403));
  });

  test(
    'parts are one-based, with CID validation and rotated dimensions',
    () async {
      final videoParts = VideoParts(
        Request(),
        account: () => activeAccounts.heartbeat,
      );
      body = {
        'code': 0,
        'data': [
          {
            'cid': 7,
            'dimension': {'width': 1920, 'height': 1080, 'rotate': 1},
          },
          {'cid': 11},
        ],
      };
      final concurrent = await Future.wait([
        videoParts.lookup(aid: 1),
        videoParts.lookup(aid: 1, part: 2),
      ]);
      expect(requests, hasLength(1));
      expect(requests.single.extra['account'], same(activeAccounts.heartbeat));
      expect(concurrent.last.data?.cid, 11);
      final first = concurrent.first.data!;
      expect(first.cid, 7);
      expect(first.dimension?.isVertical, isTrue);
      expect((await videoParts.lookup(aid: 1, cid: 11)).data?.cid, 11);
      expect((await videoParts.lookup(aid: 1, part: 2)).data?.cid, 11);
      expect(
        (await videoParts.lookup(aid: 1, part: 2, cid: 7)).data,
        isNull,
      );
      for (final part in [-1, 0, 3]) {
        expect((await videoParts.lookup(aid: 1, part: part)).data, isNull);
      }
      body = {'code': -404, 'message': 'missing'};
      expect(
        await videoParts.lookup(aid: 1),
        const Failure('missing', code: -404),
      );
    },
  );
}
