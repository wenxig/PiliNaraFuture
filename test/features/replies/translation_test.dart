import 'dart:async';

import 'package:dio/dio.dart';
import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/replies/application/translation.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart';
import 'package:pilinarafuture/grpc/reply.dart';

class _Translations extends ReplyGrpc {
  final requests = <Completer<LoadingState<TranslateReplyResp>>>[];
  final tokens = <CancelToken?>[];

  @override
  Future<LoadingState<TranslateReplyResp>> translateReply(
    TranslateReplyReq query,
    CancelToken? token,
  ) {
    expect(query.oid, Int64(2));
    expect(query.type, Int64.ONE);
    expect(query.rpids, [Int64(3)]);
    final job = Completer<LoadingState<TranslateReplyResp>>();
    requests.add(job);
    tokens.add(token);
    return job.future;
  }

  void finish(int index, {int id = 3, int subject = 2}) {
    requests[index].complete(
      Success(
        TranslateReplyResp(
          translatedReplies: [
            MapEntry(
              Int64(3),
              ReplyInfo(
                id: Int64(id),
                oid: Int64(subject),
                translatedContent: Content(message: '翻译文本'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void main() {
  late _Translations source;
  late ReplyTranslations entries;
  late ReplyTranslation view;
  late ReplyInfo row;
  late List<Failure?> errors;
  var revision = 0;
  void owner() {}
  ReplyInfo original() => ReplyInfo(
    id: Int64(3),
    oid: Int64(2),
    type: Int64.ONE,
    content: Content(message: 'Original'),
  );
  setUp(() {
    row = original()..freeze();
    errors = [];
    source = _Translations();
    entries = ReplyTranslations(source: source, revision: () => revision);
    view = entries.forRow(row)..addListener(owner);
  });
  test('duplicate taps join, switching to the original and back reuses the result on a read-only row', () async {
    final request = view.toggle(errors.add);
    expect(view.busy, isTrue);
    expect(view.content, same(row.content));
    expect(entries.forRow(row).toggle(errors.add), same(request));
    expect(source.requests, hasLength(1));
    source.finish(0);
    await request;
    expect(view.busy, isFalse);
    expect(view.content.message, '翻译文本');
    expect(row.hasTranslatedContent(), isFalse);
    expect(view.showing, isTrue);
    await view.toggle(errors.add);
    expect(view.content.message, 'Original');
    await view.toggle(errors.add);
    expect(view.content.message, '翻译文本');
    expect(source.requests, hasLength(1));
    expect(errors, isEmpty);
    expect(entries.forRow(original()).showing, isFalse);
  });
  test(
    'last viewer detaches the old request without cancelling a replacement',
    () async {
      void another() {}
      view.addListener(another);
      final old = view.toggle(errors.add);
      view.removeListener(owner);
      expect(source.tokens.single!.isCancelled, isFalse);
      view.removeListener(another);
      expect(source.tokens.single!.isCancelled, isTrue);
      view.addListener(owner);
      final next = view.toggle(errors.add);
      source.finish(0);
      await old;
      expect(view.busy, isTrue);
      expect(view.showing, isFalse);
      source.finish(1);
      await next;
      expect(view.showing, isTrue);
      expect(errors, isEmpty);
    },
  );
  test('account changes, mismatched subjects and failed requests never replace the text', () async {
    final old = view.toggle(errors.add);
    revision++;
    source.finish(0);
    await old;
    expect(view.showing, isFalse);
    expect(errors, isEmpty);
    final mismatch = view.toggle(errors.add);
    source.finish(1, subject: 5);
    await mismatch;
    final missing = view.toggle(errors.add);
    source.finish(2, id: 4);
    await missing;
    const failure = Failure('offline');
    final network = view.toggle(errors.add);
    source.requests.last.complete(failure);
    await network;
    expect(errors, [null, null, failure]);
    expect(view.busy, isFalse);
    expect(view.content, same(row.content));
  });
  test('a supplied translation is shown with no request', () async {
    final preload = original()
      ..translatedContent = Content(message: '已译')
      ..ensureReplyControl().showTranslation = true;
    final entry = entries.forRow(preload);
    expect(entry.content.message, '已译');
    await entry.toggle(errors.add);
    expect(entry.content.message, 'Original');
    expect(preload.replyControl.showTranslation, isTrue);
    expect(source.requests, isEmpty);
  });
}
