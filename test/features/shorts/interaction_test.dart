import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/data/assignment.dart';
import 'package:pilinarafuture/features/shorts/presentation/interaction.dart';
import 'package:pilinarafuture/features/video/application/reactions.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/models_new/video/video_relation/data.dart';

import '../discovery/fixtures.dart';

const _video = ShortsVideo(
  bvid: 'BV17x411w7KC',
  aid: 170001,
  cid: 1,
  title: 'item',
  cover: '',
  duration: 30,
);

void main() {
  final owner = feedAccount(1);
  setUp(() => activeAccounts.apply({.main: owner}, hasLogin: true));
  tearDown(() => activeAccounts.restore([]));
  test(
    'a delayed relationship read only updates fields without newer writes',
    () async {
      final pending = Completer<LoadingState<VideoRelation>>();
      final liked = Completer<LoadingState<ReactionReceipt>>();
      final writes = <bool>[];
      final actions = ShortsInteraction(
        _video,
        read: ({required bvid, cancelToken}) => pending.future,
        writeLike: (_, value) {
          writes.add(value);
          return liked.future;
        },
      );
      addTearDown(actions.dispose);
      final relation = actions.loadRelation();
      expect(actions.loadRelation(), same(relation));
      final toggled = actions.toggleLike();
      final double = actions.likeIfNeeded();
      expect(writes, [true]);
      liked.complete(const Success(ReactionReceipt(like: true)));
      expect(await toggled, isTrue);
      expect(await double, isTrue);
      actions.updateFavCount(1);
      actions.hasFav.value = true;
      pending.complete(
        Success(
          VideoRelation.fromJson({
            'like': false,
            'favorite': false,
            'attention': true,
          }),
        ),
      );
      await relation;
      expect((actions.meta.liked, actions.meta.like), (true, 1));
      expect(actions.hasFav.value, isTrue);
      expect(actions.meta.followed, isTrue);
    },
  );
  test('main A → B → A invalidates pending writes and hidden pages stop relationship reads', () async {
    final tokens = <CancelToken>[];
    final requests = <Completer<LoadingState<VideoRelation>>>[];
    final reply = Completer<LoadingState<ReactionReceipt>>();
    final actions = ShortsInteraction(
      _video,
      read: ({required bvid, cancelToken}) {
        tokens.add(cancelToken!);
        final read = Completer<LoadingState<VideoRelation>>();
        requests.add(read);
        return read.future;
      },
      writeLike: (_, _) => reply.future,
    );
    final folders = ResourceFolders(1, 2);
    final first = actions.loadRelation();
    final pending = actions.toggleLike();
    activeAccounts
      ..apply({.main: feedAccount(2)}, hasLogin: true)
      ..apply({.main: owner}, hasLogin: true);
    expect(folders.current, isFalse);
    expect(tokens.map((t) => t.isCancelled), [true, true, false]);
    final last = actions.loadRelation();
    requests.last.complete(Success(VideoRelation.fromJson({'favorite': true})));
    await last;
    for (final read in requests.take(2)) {
      read.complete(Success(VideoRelation.fromJson({'like': true})));
    }
    reply.complete(
      const Success(ReactionReceipt(like: true, message: 'stale')),
    );
    expect(await pending, isFalse);
    await first;
    expect(actions.meta.liked, isFalse);
    expect(actions.hasFav.value, isTrue);
    final hidden = actions.loadRelation();
    actions.pause();
    expect(tokens.last.isCancelled, isTrue);
    activeAccounts.restore([]);
    expect(requests, hasLength(4));
    requests.last.complete(
      Success(VideoRelation.fromJson({'attention': true})),
    );
    await hidden;
    expect(actions.meta.followed, isFalse);
    expect(actions.hasFav.value, isFalse);
    actions
      ..dispose()
      ..setReplyCount(5)
      ..bumpShare()
      ..updateFavCount(2);
    expect(
      (actions.meta.reply, actions.meta.favorite, actions.meta.share),
      (0, 0, 0),
    );
  });
}
