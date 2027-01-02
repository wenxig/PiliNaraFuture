import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/data/archive.dart';
import 'package:pilinarafuture/features/replies/data/commands.dart';
import 'package:pilinarafuture/features/replies/data/posted_reply.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/transport/executor.dart';
import 'package:pilinarafuture/observability/performance.dart';

Map<String, dynamic> webReply() => {
  'rpid': '9007199254740993',
  'oid': 45,
  'content': {
    'message': 'PRIVATE',
    'members': [
      {'mid': '17'},
    ],
    'emote': {
      'wave': {
        'meta': {'size': 2},
        'text': 'wave',
      },
    },
  },
  'member': {
    'uname': 'name',
    'avatar': 'avatar',
    'mid': '111',
    'level_info': {'current_level': 4},
    'vip': {'vipType': 2, 'vipStatus': 1},
    'official_verify': {'type': -1},
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Box<Uint8List> box;
  late ReplyArchive archive;
  late ReplyCommands commands;
  final requests = <RequestOptions>[];
  late Map<String, dynamic> body;
  setUp(() async {
    box = await Hive.openBox<Uint8List>('archive', bytes: Uint8List(0));
    archive = ReplyArchive(() => box);
    requests.clear();
    final dio = Dio(BaseOptions(baseUrl: 'https://example.invalid'));
    addTearDown(dio.close);
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          requests.add(options);
          handler.resolve(Response(requestOptions: options, data: body));
        },
      ),
    );
    commands = ReplyCommands(
      RequestExecutor(dio, resources: () => dio),
      archive,
      csrf: () => 'synthetic',
    );
    body = {
      'code': 0,
      'data': {'reply': webReply()},
    };
  });
  tearDown(() async {
    await Hive.close();
    appPerformance.clear();
  });

  test(
    'web fields convert without mutating nested maps or losing a large ID',
    () {
      final raw = webReply();
      final reply = postedReply(raw);
      expect(raw, webReply());
      expect(reply.id.toString(), '9007199254740993');
      expect(reply.member.name, 'name');
      expect(reply.member.face, 'avatar');
      expect(reply.member.level, Int64(4));
      expect(reply.member.vipType, Int64(2));
      expect(reply.content.emotes['wave']?.size, Int64(2));
      expect(reply.content.message, 'PRIVATE');
      expect(
        () => postedReply(webReply()..remove('rpid')),
        throwsFormatException,
      );
    },
  );

  test(
    'legacy JSON validates the full batch before updating a typed box',
    () async {
      final parent = postedReply(webReply())..trackInfo = 'sensitive';
      parent.replies.add(ReplyInfo(id: Int64(9)));
      await archive.save(parent, withChildren: false);
      expect(parent.trackInfo, 'sensitive');
      expect(parent.replies, hasLength(1));
      expect(archive.read().single.hasTrackInfo(), isFalse);
      expect(archive.read().single.replies, isEmpty);
      final backup = jsonDecode(
        jsonEncode(archive.read().map((r) => r.toProto3Json()).toList()),
      ) as List;
      await archive.clear();
      await expectLater(
        archive.restore([...backup, <String, dynamic>{}]),
        throwsFormatException,
      );
      expect(archive.read(), isEmpty);
      await archive.restore(backup);
      await archive.save(ReplyInfo(id: Int64(77), ctime: Int64(12)));
      expect(archive.newestFirst().first.id, Int64(77));
      expect(box.keys, contains('9007199254740993'));
      final disabled = ReplyArchive(() => null);
      await disabled.save(parent);
      await disabled.restore(backup);
      expect(disabled.enabled, isFalse);
      expect(disabled.read(), isEmpty);
    },
  );

  test('切换置顶保留原表单及正反操作值', () async {
    for (final pinned in [true, false]) {
      await commands.setPinned(
        oid: 12,
        type: 1,
        rpid: Int64.MAX_VALUE,
        pinned: pinned,
      );
      final options = requests.last;
      expect(options.path, Api.replyTop);
      expect(options.method, 'POST');
      expect(options.contentType, Headers.formUrlEncodedContentType);
      expect(options.data, {
        'oid': 12,
        'type': 1,
        'rpid': Int64.MAX_VALUE,
        'action': pinned ? 1 : 0,
        'csrf': 'synthetic',
      });
    }
  });

  test('举报保留原 POST 表单字段，并保留 64 位标识', () async {
    await commands.report(
      oid: Int64(45),
      rpid: Int64.MAX_VALUE,
      banUid: false,
      reasonType: 3,
    );
    expect(requests.single.method, 'POST');
    expect(requests.single.path, Api.replyReport);
    expect(requests.single.contentType, Headers.formUrlEncodedContentType);
    expect(requests.single.data, {
      'add_blacklist': false,
      'csrf': 'synthetic',
      'gaia_source': 'main_h5',
      'oid': Int64(45),
      'platform': 'android',
      'reason': 3,
      'rpid': Int64.MAX_VALUE,
      'scene': 'main',
      'type': 1,
    });
    body = {'code': -101, 'message': 'denied'};
    final failed = await commands.report(
      oid: 45,
      rpid: 3,
      reasonType: 0,
      reasonDesc: 'reason',
    );
    expect((failed as Failure).code, -101);
    expect(requests.last.data['content'], 'reason');
    expect(requests.last.data['add_blacklist'], isTrue);
  });

  test(
    'preserves form fields and only removes a saved post after acknowledgment',
    () async {
      final sent = await commands.post(
        type: 1,
        oid: 45,
        root: 39,
        parent: 38,
        message: 'PRIVATE',
        atNameToMid: {'alias': 1},
        pictures: ['one'],
        syncToDynamic: true,
      );
      expect(requests.single.method, 'POST');
      expect(requests.single.path, Api.replyAdd);
      expect(requests.single.contentType, Headers.formUrlEncodedContentType);
      expect(requests.single.data, {
        'oid': 45,
        'type': 1,
        'root': 39,
        'parent': 38,
        'message': 'PRIVATE',
        'at_name_to_mid': '{"alias":1}',
        'pictures': '["one"]',
        'sync_to_dynamic': 1,
        'csrf': 'synthetic',
      });
      final id = sent.data!.id.toInt();
      expect(archive.read().single.id.toInt(), id);
      body = {'code': -101, 'message': 'denied'};
      final failed = await commands.remove(type: 1, oid: 45, rpid: id);
      expect((failed as Failure).code, -101);
      expect(archive.read(), hasLength(1));
      body = {'code': 0};
      expect(
        (await commands.remove(type: 1, oid: 45, rpid: id)).isSuccess,
        isTrue,
      );
      expect(requests.last.path, Api.replyDel);
      expect(archive.read(), isEmpty);
    },
  );

  test(
    'malformed reply and a closed box never turn a server success into a retry',
    () async {
      appPerformance.start();
      await box.close();
      final success = await commands.post(type: 1, oid: 45, message: 'PRIVATE');
      expect(success.data?.content.message, 'PRIVATE');
      body = {'code': 0};
      final partial = await commands.post(type: 1, oid: 45, message: 'PRIVATE');
      expect(partial.data, isNull);
      await appPerformance.stop();
      expect(requests, hasLength(2));
      final report = appPerformance.report!;
      expect(report.spans.map((s) => s.outcome), [
        Outcome.failed,
        Outcome.failed,
      ]);
      expect(jsonEncode(report), isNot(contains('PRIVATE')));
    },
  );
}
