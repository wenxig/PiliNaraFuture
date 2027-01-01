import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/messages/application/history.dart';
import 'package:pilinarafuture/features/messages/data/thread.dart';
import 'package:pilinarafuture/grpc/bilibili/im/interfaces/v1.pb.dart';
import 'package:pilinarafuture/grpc/bilibili/im/type.pb.dart';
import 'package:pilinarafuture/pages/whisper_detail/controller.dart';

Msg row(int key, {int? seq, MsgType? type, int sender = 12}) => Msg(
  senderUid: Int64(sender),
  msgKey: Int64(key),
  msgSeqno: Int64(seq ?? key),
  msgType: (type ?? MsgType.EN_MSG_TYPE_TEXT).value,
  content: '{"content":"fixture"}',
);

final class _Source implements ThreadSource {
  @override
  bool current = true;
  @override
  int? sender = 12;
  final reads = <Int64?>[];
  final acknowledgements = <Int64>[];
  final posts = <OutgoingMessage>[];
  final posted = Completer<void>();
  final uploading = Completer<CancelToken>();
  final photoResult = Completer<LoadingState<OutgoingMessage>>();
  final sent = Completer<LoadingState<void>>();
  RspSessionMsg page = RspSessionMsg(messages: [row(3), row(2)], hasMore: 1);
  Completer<void>? barrier;
  Failure? failure;

  @override
  Future<LoadingState<RspSessionMsg>> read(Int64? before) async {
    reads.add(before);
    final data = page;
    await barrier?.future;
    return failure ?? Success(data);
  }

  @override
  Future<LoadingState<void>> acknowledge(Int64 sequence) async {
    acknowledgements.add(sequence);
    return const Success(null);
  }

  @override
  Future<LoadingState<void>> post(int receiver, OutgoingMessage message) {
    expect(receiver, 22);
    posts.add(message);
    posted.complete();
    return sent.future;
  }

  @override
  Future<LoadingState<OutgoingMessage>> photo(String path, CancelToken token) {
    uploading.complete(token);
    return photoResult.future;
  }

  @override
  Future<LoadingState<void>> report(Msg row, int reason, String description) =>
      throw StateError('stale report');
}

void main() {
  const input = (
    talkerId: 21,
    name: 'chat',
    face: null,
    mid: 22,
    isLive: false,
  );
  late _Source source;
  late WhisperDetailController model;
  List<Msg> rows() => model.loadingState.peek().data!;
  setUp(() async {
    source = _Source();
    model = WhisperDetailController(input, source: source)..start();
    await model.queryData();
  });
  tearDown(() => model.dispose());

  test(
    'recall resolves a key after reorder and does not change the source',
    () async {
      final original = rows().last;
      final sending = model.recall(original);
      await source.posted.future;
      expect(source.posts.single, (
        type: MsgType.EN_MSG_TYPE_DRAW_BACK,
        body: '2',
      ));
      source.page = RspSessionMsg(messages: [row(4), row(3), row(2)]);
      await model.onRefresh();
      source.sent.complete(const Success(null));
      expect((await sending).isSuccess, isTrue);
      expect(rows().map(model.history.recalled), [false, false, true]);
      expect(source.page.messages.last.msgStatus, 0);
      expect((await model.recall(original)).isSuccess, isFalse);
      expect((await model.recall(row(4, sender: 99))).isSuccess, isFalse);
      expect(source.posts, hasLength(1));
    },
  );

  test(
    'retraction during a refresh wins over the older server status',
    () async {
      final recall = model.recall(rows().first);
      await source.posted.future;
      source.barrier = Completer<void>();
      final loading = model.onRefresh();
      source.sent.complete(const Success(null));
      await recall;
      source.barrier!.complete();
      await loading;
      expect(model.history.recalled(rows().first), isTrue);
    },
  );

  test(
    'overlap, recall notifications and stalled cursors keep old rows usable',
    () async {
      source.page = RspSessionMsg(
        messages: [
          row(2),
          row(9, seq: 1, type: .EN_MSG_TYPE_DRAW_BACK),
        ],
        hasMore: 1,
      );
      await model.onLoadMore();
      expect(rows().map((row) => row.msgKey.toInt()), [3, 2]);
      expect(model.manual, isTrue);
      expect(source.page.messages, hasLength(2));
      source.page = RspSessionMsg(messages: [row(1)], hasMore: 1);
      await model.onLoadMore();
      expect(model.isEnd, isTrue);
      expect(model.manual, isFalse);
      await model.onLoadMore();
      expect(source.reads, [null, Int64(2), Int64.ONE]);
      expect(rows(), hasLength(3));
    },
  );

  test('a failed page is retryable without consuming its cursor', () async {
    source.failure = const Failure('offline');
    await model.onLoadMore();
    expect((model.manual, rows().length), (true, 2));
    source
      ..failure = null
      ..page = RspSessionMsg(messages: [row(2), row(1)]);
    await model.onLoadMore();
    expect(source.reads, [null, Int64(2), Int64(2)]);
    expect((model.manual, rows().length), (false, 3));
    source.page = RspSessionMsg(
      messages: [
        row(5)
          ..msgType = 18
          ..msgSource = 18,
      ],
    );
    await model.onRefresh();
    expect(source.acknowledgements, [Int64(2), Int64.ONE]);
  });

  test('one matcher per emote dictionary, escaped labels and no empty alternatives', () {
    final emote = EmotionInfo(text: '[.*]', url: 'smile');
    final first = RspSessionMsg(
      eInfos: [
        emote,
        EmotionInfo(text: ''),
      ],
    );
    final list = MessageHistory()..append(first, refresh: true);
    final pattern = list.pattern;
    expect(
      pattern
          .allMatches('a[.*]b https://test.invalid/c')
          .map((match) => match[0]),
      ['[.*]', 'https://test.invalid/c'],
    );
    list.append(first, refresh: false);
    expect(list.pattern, same(pattern));
    expect(list.emote('[.*]'), same(emote));
    list.append(RspSessionMsg(), refresh: true);
    expect(list.pattern.hasMatch('[.*]'), isFalse);
  });

  test(
    'picker and uploader have one owner and releasing the page cancels upload',
    () async {
      var releases = 0;
      final sending = model.sendImage(
        () async => (
          path: 'file',
          release: () {
            releases++;
            return Future<void>.value();
          },
        ),
      );
      expect(model.phase.peek(), SendPhase.picking);
      expect((await model.sendText('ignored')).isSuccess, isFalse);
      final token = await source.uploading.future;
      expect(model.phase.peek(), SendPhase.uploading);
      model.dispose();
      expect(token.isCancelled, isTrue);
      source.photoResult.complete(
        const Success((type: MsgType.EN_MSG_TYPE_PIC, body: '{}')),
      );
      expect((await sending).isSuccess, isFalse);
      expect((releases, source.posts.length), (1, 0));
    },
  );

  test('switching account while picking releases the file and cannot upload or report', () async {
    final picked = Completer<SelectedPhoto?>();
    var released = false;
    final sending = model.sendImage(() => picked.future);
    source.current = false;
    picked.complete((
      path: 'file',
      release: () {
        released = true;
        return Future<void>.value();
      },
    ));
    expect((await sending).isSuccess, isFalse);
    expect(released, isTrue);
    expect(source.uploading.isCompleted, isFalse);
    expect((await model.onReport(rows().first, 1, '')).isSuccess, isFalse);
    expect(source.posts, isEmpty);
  });

  test(
    'failed upload unlocks the editor and a later text is sent exactly once',
    () async {
      final first = model.sendImage(() async => (path: 'file', release: null));
      await source.uploading.future;
      source.photoResult.complete(const Failure('offline'));
      expect(await first, const Failure('offline'));
      expect(model.phase.peek(), isNull);
      final message = model.sendText('a"图');
      await source.posted.future;
      expect(jsonDecode(source.posts.single.body), {'content': 'a"图'});
      expect(source.posts.single.type, MsgType.EN_MSG_TYPE_TEXT);
      source.sent.complete(const Success(null));
      expect((await message).isSuccess, isTrue);
      expect(source.reads, [null, null]);
    },
  );

  test(
    'an old delivery cannot refresh the next account or clear its text',
    () async {
      final message = model.sendText('outbound');
      await source.posted.future;
      source.current = false;
      source.sent.complete(const Success(null));
      final result = await message;
      expect(result, const Failure(null, kind: FailureKind.cancelled));
      expect(source.reads, [null]);
    },
  );
}
