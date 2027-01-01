import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/application/submission.dart';
import 'package:pilinarafuture/features/dynamics/domain/post_payload.dart';

void main() {
  group('existing dynamic post contracts', () {
    test('text and successful submissions without any optional data', () {
      final post = PostPayload(rawText: 'original');
      expect(post.encode('upload'), {
        'dyn_req': {
          'content': {
            'contents': [
              {'raw_text': 'original', 'type': 1, 'biz_id': ''},
            ],
          },
          'scene': 1,
          'attach_card': null,
          'upload_id': 'upload',
          'meta': {
            'app_meta': {'from': 'create.dynamic.web', 'mobi_app': 'web'},
          },
        },
      });
      expect(post.uploadOwner(31), 31);
      expect(post.checkVisibility, isTrue);
    });
    test(
      'a rich scheduled picture post retains its reservation and options',
      () {
        final text = [
          {'raw_text': '@A', 'type': 2, 'biz_id': '3'},
        ];
        final photos = [
          {'img_src': 'photo'},
        ];
        final post = PostPayload(
          replyOption: .choose,
          pictures: photos,
          publishTime: 999,
          extraContent: text,
          title: 'Title',
          topic: (id: 3, name: 'topic'),
          reservation: (
            id: 8,
          ),
        );
        final req = post.encode('u')['dyn_req'] as Map;
        expect(req['scene'], 2);
        expect(req['option'], {'timer_pub_time': 999, 'up_choose_comment': 1});
        expect(req['content'], {'contents': text, 'title': 'Title'});
        expect(req['pics'], photos);
        expect(req['attach_card'], {
          'common_card': {
            'type': 14,
            'biz_id': 8,
            'reserve_source': 0,
            'reserve_lottery': 0,
          },
        });
        expect(req['topic'], {
          'id': 3,
          'name': 'topic',
          'from_source': 'dyn.web.list',
          'from_topic_id': 0,
        });
        expect(post.checkVisibility, isFalse);
      },
    );
    test('the original resource takes precedence and identifiers keep their wire types', () {
      final post = PostPayload(
        editingId: 15,
        repostId: 16,
        replyOption: .close,
        isPrivate: true,
        pictures: [],
        title: '',
      );
      final data = post.encode('same');
      expect(data['dyn_id_str'], '15');
      expect(data['web_repost_src'], {'dyn_id_str': '16'});
      expect(data['dyn_req']['scene'], 4);
      expect(data['dyn_req']['content'], {'contents': <Object?>[]});
      expect(data['dyn_req']['option'], {'private_pub': 1, 'close_comment': 1});
      expect(data['dyn_req']['upload_id'], 'same');
      expect(post.checkVisibility, isFalse);
      final repost = PostPayload(repostId: 16).encode('u');
      expect(repost['web_repost_src'], {'dyn_id_str': 16});
      expect(repost['dyn_req']['scene'], 4);
      final clip = PostPayload(rid: 82, dynType: 8);
      expect(clip.uploadOwner(12), 0);
      expect(clip.encode('x')['dyn_req']['scene'], 5);
      expect(clip.encode('x')['web_repost_src'], {
        'revs_id': {'rid': 82, 'dyn_type': 8},
      });
      expect(
        PostPayload(replyOption: .allow).encode('u')['dyn_req']['option'],
        isEmpty,
      );
      expect(PostPayload(isPrivate: true).checkVisibility, isFalse);
    });
  });
  group('repost receipts', () {
    test(
      'comments wait for confirmation and are never sent on a failed post',
      () async {
        var replies = 0;
        final response = Completer<LoadingState<Object?>>();
        final pending = submitPost(
          current: () => true,
          send: () => response.future,
          comment: () async {
            replies++;
            return const Success(null);
          },
        );
        expect(replies, 0);
        const error = Failure('rejected');
        response.complete(error);
        expect(await pending, same(error));
        expect(replies, 0);
      },
    );
    test(
      'an account switch blocks the comment and future submissions',
      () async {
        var actor = true;
        final response = Completer<LoadingState<Object?>>();
        var sent = 0;
        Future<LoadingState<PostReceipt>> submit() => submitPost(
          current: () => actor,
          send: () {
            sent++;
            return response.future;
          },
          comment: () => throw StateError('wrong actor'),
        );
        final pending = submit();
        actor = false;
        response.complete(const Success(21));
        expect((await pending).data, (id: 21, commentFailure: null));
        expect((await submit() as Failure).kind, FailureKind.cancelled);
        expect(sent, 1);
      },
    );
    test(
      'partial failure preserves the confirmed repost with or without an ID',
      () async {
        for (final id in [42, null]) {
          final sent = await submitPost(
            current: () => true,
            send: () async => Success(id),
            comment: () async => const Failure('declined'),
          );
          expect(sent.data.id, id);
          expect(sent.data.commentFailure, const Failure('declined'));
        }
        final sent = await submitPost(
          current: () => true,
          send: () async => const Success('ok'),
          comment: () => throw StateError('local'),
        );
        expect(sent.data.id, 'ok');
        expect(sent.data.commentFailure?.kind, FailureKind.unavailable);
      },
    );
    test(
      'the optional comment follows the primary post exactly once',
      () async {
        final calls = <int>[];
        final receipt = await submitPost(
          current: () => true,
          send: () async {
            calls.add(1);
            return const Success('2');
          },
          comment: () async {
            calls.add(2);
            return const Success(null);
          },
        );
        expect(receipt.data, (id: '2', commentFailure: null));
        expect(calls, [1, 2]);
      },
    );
  });
}
