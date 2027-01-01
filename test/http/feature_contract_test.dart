import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/data/profile.dart';
import 'package:pilinarafuture/features/favorites/domain/folder.dart';
import 'package:pilinarafuture/features/people/application/relationships.dart';
import 'package:pilinarafuture/features/people/data/directory.dart';
import 'package:pilinarafuture/features/people/data/relationships.dart';
import 'package:pilinarafuture/features/video/data/parts.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/http/live.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/http/reply.dart';
import 'package:pilinarafuture/http/user.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory temp;
  late Object body;
  final requests = <RequestOptions>[];
  setUpAll(() async {
    temp = await Directory.systemTemp.createTemp('feature-contract-');
    Hive.init(temp.path);
    localBoxes.setting = await Hive.openBox('setting');
    localBoxes.localCache = await Hive.openBox('localCache');
    biliHttp.api.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          handler.resolve(Response(requestOptions: options, data: body));
        },
      ),
    );
  });
  setUp(requests.clear);
  test(
    'missing app credentials cannot produce a malformed tag request',
    () async {
      final result = await LiveHttp.setLiveFavTag(ids: '5');
      expect((result as Failure).kind, FailureKind.unavailable);
      expect(requests, isEmpty);
    },
  );

  test('live area order uses the existing signed tag payload', () async {
    final owner = activeAccounts.main;
    final actor = LoginAccount(
      BiliCookieJar.fromJson({'DedeUserID': '17', 'bili_jct': 'test'}),
      'local-fixture',
      null,
      null,
      'test',
    );
    activeAccounts.apply({.main: actor}, hasLogin: true);
    addTearDown(
      () => activeAccounts.apply({.main: owner}, hasLogin: owner.isLogin),
    );
    body = {
      'code': 0,
      'data': {
        'tags': [
          {'id': '71'},
          {'id': 5},
        ],
      },
    };
    final tags = await LiveHttp.getLiveFavTag();
    expect(tags.data.map((e) => e.id), ['71', 5]);
    expect(requests.last.method, 'GET');
    expect(requests.last.path, Api.getLiveFavTag);
    expect(requests.last.extra['account'], same(activeAccounts.main));
    body = {'code': 0};
    await LiveHttp.setLiveFavTag(ids: '5,71');
    final write = requests.last;
    expect(write.method, 'POST');
    expect(write.path, Api.setLiveFavTag);
    expect(write.extra['account'], same(activeAccounts.main));
    expect(write.data['tags'], '5,71');
    expect(write.data['access_key'], actor.accessKey);
    expect(write.data['platform'], 'android');
    expect(write.contentType, Headers.formUrlEncodedContentType);
    body = {
      'code': 0,
      'data': {'list': <Object?>[]},
    };
    expect((await LiveHttp.liveAreaList()).data, isEmpty);
    expect(requests.last.path, Api.liveAreaList);
  });

  test(
    'reply targets retain form fields for both reactions and undo',
    () async {
      body = {'code': 0};
      for (final positive in [false, true]) {
        for (final enabled in [false, true]) {
          final result = await ReplyHttp.reactToReply(
            positive: positive,
            type: 11,
            oid: 501,
            rpid: 69,
            enabled: enabled,
          );
          expect(result.isSuccess, true);
          final req = requests.last;
          expect(req.method, 'POST');
          expect(req.path, positive ? Api.likeReply : Api.hateReply);
          expect(req.extra['account'], same(activeAccounts.main));
          expect(req.data, {
            'type': 11,
            'oid': 501,
            'rpid': 69,
            'action': enabled ? 1 : 0,
            'csrf': activeAccounts.main.csrf,
          });
          expect(req.contentType, Headers.formUrlEncodedContentType);
        }
      }
    },
  );

  test(
    'like and poll submissions keep the original parameter locations',
    () async {
      final actor = activeAccounts.main;
      body = {'code': 0};
      for (final up in [1, 2]) {
        await DynamicsHttp.thumbDynamic(dynamicId: '751', up: up);
        final req = requests.last;
        expect(req.path, Api.thumbDynamic);
        expect(req.queryParameters['csrf'], actor.csrf);
        expect(req.extra['account'], same(actor));
        expect(req.data, {
          'dyn_id_str': '751',
          'up': up,
          'spmid': '333.1365.0.0',
        });
      }
      body = {
        'code': 0,
        'data': {
          'vote_info': {
            'vote_id': 1,
            'my_votes': [4, 2],
          },
        },
      };
      final result = await DynamicsHttp.doVote(
        voteId: 1,
        votes: [4, 2],
        anonymous: true,
        dynamicId: 751,
      );
      final req = requests.last;
      expect(result.data.myVotes, [4, 2]);
      expect(req.path, Api.doVote);
      expect(req.queryParameters['csrf'], actor.csrf);
      expect(req.extra['account'], same(actor));
      expect(req.data, {
        'vote_id': 1,
        'votes': [4, 2],
        'voter_uid': actor.mid,
        'status': 1,
        'op_bit': 0,
        'dynamic_id': 751,
        'csrf_token': actor.csrf,
        'csrf': actor.csrf,
      });
    },
  );

  test(
    'topic buttons continue using distinct urls and correct actor',
    () async {
      body = {'code': 0};
      await FavHttp.addFavTopic(21);
      await FavHttp.delFavTopic(21);
      await FavHttp.likeTopic(21, false);
      await FavHttp.likeTopic(21, true);
      expect(requests.map((r) => r.path), [
        Api.addFavTopic,
        Api.delFavTopic,
        Api.likeTopic,
        Api.likeTopic,
      ]);
      for (final r in requests) {
        expect(r.method, 'POST');
        expect(r.extra['account'], same(activeAccounts.main));
        expect(r.data['topic_id'], 21);
        expect(r.data['csrf'], activeAccounts.main.csrf);
      }
      expect(requests[2].data['action'], 'like');
      expect(requests[3].data['action'], 'cancel_like');
    },
  );

  tearDownAll(() async {
    await networkSession.close();
    await Hive.close();
    await temp.delete(recursive: true);
  });

  test('reminder toggling retains both existing POST contracts', () async {
    body = {'code': 0};
    for (final booked in [false, true]) {
      await UserHttp.spaceReserve(sid: 21, isFollow: booked);
      expect(requests.last.method, 'POST');
      expect(
        requests.last.path,
        booked ? Api.spaceReserveCancel : Api.spaceReserve,
      );
      expect(requests.last.data['sid'], 21);
      expect(requests.last.extra['account'], same(activeAccounts.main));
    }
  });

  test('relation operations preserve legacy verbs, fields and actor', () async {
    final owner = activeAccounts.main;
    final actor = LoginAccount(
      BiliCookieJar.fromJson({'DedeUserID': '17', 'bili_jct': 'test'}),
      null,
      null,
      null,
      'test',
    );
    activeAccounts.apply({.main: actor}, hasLogin: true);
    addTearDown(
      () => activeAccounts.apply({.main: owner}, hasLogin: owner.isLogin),
    );
    final session = activeRelationships;
    body = {
      'code': 0,
      'data': {'attribute': 2},
    };
    expect((await session.read(42)).data.attribute, 2);
    expect(requests.single.method, 'GET');
    expect(requests.single.path, Api.relation);
    expect(requests.single.queryParameters['fid'], 42);
    body = {'code': 0};
    for (final (action, code) in <(RelationChange, int)>[
      (.follow, 1),
      (.unfollow, 2),
      (.block, 5),
      (.unblock, 6),
      (.removeFan, 7),
    ]) {
      expect((await session.change(42, action)).isSuccess, isTrue);
      final request = requests.last;
      expect(request.method, 'POST');
      expect(request.path, Api.relationMod);
      expect(request.data['act'], code);
      if (action == .block) expect(people.blocked, contains(42));
      if (action == .unblock) expect(people.blocked, isNot(contains(42)));
      expect(request.data['fid'], 42);
      expect(request.data['re_src'], 11);
      expect(request.data['csrf'], actor.csrf);
    }
    await session.change(42, .addSpecial);
    expect(requests.last.path, Api.addSpecial);
    await session.change(42, .removeSpecial);
    expect(requests.last.path, Api.delSpecial);
    await session.setGroups(42, [-10, 7]);
    expect(requests.last.path, Api.addUsers);
    expect(requests.last.data['tagids'], '-10,7');
    expect(requests.last.data['fids'], '42');
    await session.setGroups(42, []);
    expect(requests.last.data['tagids'], '0');
    expect(requests.every((o) => identical(o.extra['account'], actor)), isTrue);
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

  test(
    'profile, mine and subscriptions retain both folder query shapes',
    () async {
      body = {
        'code': 0,
        'data': {
          'count': 2,
          'list': [
            {
              'id': 43,
              'type': 21,
              'media_id': 77,
              'media_count': 13,
              'title': 'folder',
            },
          ],
          'has_more': true,
        },
      };
      for (final source in FolderSource.values) {
        final old = source == FolderSource.created
            ? await FavHttp.userfavFolder(pn: 2, ps: 20, mid: 31)
            : await UserHttp.userSubFolder(pn: 2, ps: 20, mid: 31);
        expect(old.isSuccess, isTrue);
        final existing = requests.last;
        final page = await profileFolderPage(source, 31, 2, CancelToken());
        expect(page.data.hasMore, isTrue);
        expect(page.data.rows.single.mediaId, 77);
        final collected = source == FolderSource.collected;
        for (final request in [existing, requests.last]) {
          expect(
            request.path,
            collected ? Api.userSubFolder : Api.userFavFolder,
          );
          expect(request.method, 'GET');
          expect(request.queryParameters, containsPair('up_mid', 31));
          expect(request.queryParameters['pn'], 2);
          expect(request.queryParameters['ps'], 20);
          expect(request.queryParameters['platform'], collected ? 'web' : null);
          expect(request.extra['account'], same(activeAccounts.main));
        }
        expect(existing.queryParameters, requests.last.queryParameters);
      }
      body = {'code': 0, 'data': null};
      expect(
        (await profileFolderPage(.created, 31, 3, CancelToken())).data.hasMore,
        isFalse,
      );
      body = {
        'code': 0,
        'data': {
          'list': [0],
        },
      };
      expect(
        await profileFolderPage(.created, 31, 3, CancelToken()),
        isA<Failure>().having((f) => f.kind, 'kind', FailureKind.malformed),
      );
    },
  );

  test(
    'privacy read and write retain the same owner, form encoding and keys',
    () async {
      final owner = activeAccounts.main;
      body = {
        'code': 0,
        'data': {
          'privacy': {'disable_following': 0},
        },
      };
      final privacy = (await UserHttp.spaceSetting()).data.privacy!;
      expect(
        privacy.fields.singleWhere((e) => e.key == 'disable_following').boolVal,
        isTrue,
      );
      expect(requests.last.extra['account'], same(owner));
      expect(requests.last.queryParameters['mid'], owner.mid);
      expect(requests.last.path, Api.spaceSetting);
      final values = {'disable_following': 1, 'fav_video': null};
      body = {'code': 0};
      await UserHttp.spaceSettingMod(values);
      expect(requests.last.method, 'POST');
      expect(requests.last.path, Api.spaceSettingMod);
      expect(requests.last.extra['account'], same(owner));
      expect(requests.last.queryParameters['csrf'], owner.csrf);
      expect(requests.last.contentType, Headers.formUrlEncodedContentType);
      expect(requests.last.data, values);
    },
  );

  test('member reporting retains its distinct status protocol', () async {
    body = {'status': true};
    expect((await MemberHttp.reportMember(11, reasonV2: 3)).isSuccess, isTrue);
    expect(requests.single.extra['account'], same(activeAccounts.main));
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
        biliHttp,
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
