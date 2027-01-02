import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/features/replies/application/lists.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart';
import 'package:pilinarafuture/grpc/reply.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/path_utils.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

class _Source extends ReplyGrpc {
  final calls = <String?>[];
  final pages = <MainListReply>[];
  final detail = Completer<LoadingState<DetailListReply>>();
  CancelToken? received;

  @override
  Future<LoadingState<MainListReply>> mainList(
    MainListReq query,
    CancelToken? token,
  ) async {
    expect(query.oid, Int64(8));
    expect(query.mode, Mode.MAIN_LIST_HOT);
    received = token;
    calls.add(query.hasPagination() ? query.pagination.offset : null);
    return Success(pages.removeAt(0));
  }

  @override
  Future<LoadingState<DetailListReply>> detailList(
    DetailListReq query,
    CancelToken? token,
  ) {
    expect(query.scene, DetailListScene.REPLY);
    expect(query.root, Int64(9));
    received = token;
    return detail.future;
  }
}

void main() {
  late Directory temp;
  late ReplyFilter engine;
  late ReplyLists lists;
  late _Source source;
  var revision = 1;
  setUpAll(() async {
    temp = await Directory.systemTemp.createTemp('reply-pages');
    appSupportDirPath = temp.path;
    Hive.init(temp.path);
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    localBoxes.localCache = await Hive.openBox(
      'localCache',
      bytes: Uint8List(0),
    );
    await localBoxes.setting.put(SettingBoxKey.banWordForReply, 'spam');
  });
  tearDownAll(() async {
    await Hive.close();
    await temp.delete(recursive: true);
  });
  setUp(() {
    engine = ReplyFilter();
    source = _Source();
    lists = ReplyLists(
      revision: () => revision,
      filter: () => engine,
      source: source,
    );
    addTearDown(engine.dispose);
  });
  ReplyInfo row(int id, String text) => ReplyInfo(
    id: Int64(id),
    oid: Int64(8),
    mid: Int64(3),
    content: Content(message: text),
  );
  MainListReply page(String next, List<ReplyInfo> rows) =>
      MainListReply(replies: rows)..ensurePaginationReply().nextOffset = next;
  Future<LoadingState<MainListReply>> load({
    CancelToken? token,
  }) => lists.mainList(
    type: 1,
    oid: 8,
    mode: Mode.MAIN_LIST_HOT,
    offset: null,
    token: token,
  );
  test(
    'all filtered cursor loop ends without a second request for the same page',
    () async {
      source.pages.addAll([
        page('a', [row(1, 'spam')]),
        page('b', []),
        page('a', [row(2, 'spam')]),
      ]);
      final result = (await load()).data;
      expect(source.calls, [null, 'a', 'b']);
      expect(result.cursor.isEnd, isTrue);
      expect(engine.filteredFor('8'), hasLength(2));
    },
  );
  test(
    'continues past hidden pages but stops on pinned or visible children',
    () async {
      final top = row(4, 'top')
        ..replies.addAll([row(5, 'spam'), row(6, 'keep')]);
      source.pages.addAll([
        page('a', []),
        page('b', [row(1, 'spam')]),
        page('c', [])..upTop = top,
      ]);
      final result = (await load()).data;
      expect(source.calls, [null, 'a', 'b']);
      expect(result.upTop.replyControl.isUpTop, isTrue);
      expect(result.upTop.replies.single.id, Int64(6));
      expect(result.cursor.isEnd, isFalse);
    },
  );
  test('search previews never issue an extra request', () async {
    source.pages.add(page('b', [row(4, 'spam')]));
    final token = CancelToken();
    expect((await lists.preview(8, token)).data, isNull);
    expect(source.received, same(token));
    expect(source.calls, [null]);
  });
  test(
    'a preview returns only a valid first result after local rules',
    () async {
      final eligible = row(9, ' useful ')..ensureMember().name = 'Author';
      source.pages.add(
        page('b', [
          row(3, 'spam'),
          row(4, '   '),
          row(0, 'missing ID'),
          eligible,
          row(5, 'later'),
        ]),
      );
      final result = (await lists.preview(8, CancelToken())).data!;
      expect(result.id, Int64(9));
      expect(result.text, 'useful');
      expect(result.author, 'Author');
      expect(source.calls, [null]);
    },
  );
  test('account change discards even local filter side effects', () async {
    source.pages.add(page('b', [row(4, 'spam')]));
    final pending = load();
    revision++;
    expect(((await pending) as Failure).kind, FailureKind.cancelled);
    expect(engine.filteredFor('8'), isEmpty);
    expect(source.calls, [null]);
  });
  test(
    'cancellation reaches transport and cannot mutate an old thread',
    () async {
      final token = CancelToken();
      final removed = <Int64, ReplyInfo>{};
      final read = lists.detailList(
        type: 1,
        oid: 8,
        root: Int64(9),
        rpid: Int64.ZERO,
        mode: Mode.MAIN_LIST_HOT,
        offset: null,
        token: token,
        removed: removed,
      );
      expect(source.received, same(token));
      token.cancel();
      final root = row(9, 'root')..replies.add(row(10, 'spam'));
      source.detail.complete(Success(DetailListReply(root: root)));
      expect(((await read) as Failure).kind, FailureKind.cancelled);
      expect(root.replies, hasLength(1));
      expect(removed, isEmpty);
      expect(engine.filteredFor('8'), isEmpty);
      expect(
        ((await load(token: token)) as Failure).kind,
        FailureKind.cancelled,
      );
      expect(source.calls, isEmpty);
    },
  );
}
