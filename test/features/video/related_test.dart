import 'dart:async';

import '../discovery/fixtures.dart' show feedAccount;

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/video/presentation/related.dart';
import 'package:pilinarafuture/models/model_hot_video_item.dart';

void main() {
  late List<CancelToken> tokens;
  late List<(String, Completer<LoadingState<RelatedItems>>)> requests;
  late RelatedVideos videos;
  final a = HotVideoItemModel.fromJson({
    'bvid': 'A',
    'title': 'item',
    'duration': 60,
    'owner': <String, dynamic>{},
    'stat': <String, dynamic>{},
  });
  final b = HotVideoItemModel.fromJson({
    'bvid': 'B',
    'title': 'item',
    'duration': 60,
    'owner': <String, dynamic>{},
    'stat': <String, dynamic>{},
  });
  setUp(() {
    requests = [];
    tokens = [];
    videos = RelatedVideos(
      'source',
      load: ({required bvid, required token}) {
        final pending = Completer<LoadingState<RelatedItems>>();
        requests.add((bvid, pending));
        tokens.add(token!);
        return pending.future;
      },
    )..start();
  });
  tearDown(() {
    videos.dispose();
    activeAccounts.restore([]);
  });
  test('recommendation account switches cancel obsolete requests and pending autoplay', () async {
    final old = videos.pageRead.pending!;
    videos.playFirst(
      active: () => true,
      play: (_) => fail('old autoplay'),
      empty: () => fail('old empty'),
    );
    activeAccounts.apply({.main: feedAccount(7)}, hasLogin: true);
    expect(tokens, hasLength(1));
    activeAccounts.apply({.recommend: feedAccount(8)}, hasLogin: true);
    expect(tokens.first.isCancelled, isTrue);
    requests.last.$2.complete(Success([b]));
    await videos.pageRead.pending;
    requests.first.$2.complete(Success([a]));
    await old;
    expect(videos.loadingState.value.data, [b]);
  });
  test('picker and detail join one load, only the last pending intent starts playback', () async {
    final loaded = videos.switchTo('source');
    final played = <int>[];
    bool choose(int n) => videos.playFirst(
      active: () => true,
      play: (_) => played.add(n),
      empty: () => fail('empty'),
    );
    expect(choose(1), isFalse);
    expect(choose(2), isFalse);
    expect(requests.length, 1);
    requests.single.$2.complete(Success([a]));
    await loaded;
    await Future<void>.value();
    expect(played, [2]);
    expect(choose(3), isTrue);
    expect(played, [2, 3]);
  });
  test(
    'A → B → A drops stale choices, responses and row removal acknowledgements',
    () async {
      final first = videos.pageRead.pending!;
      var played = false;
      videos.playFirst(
        active: () => true,
        play: (_) => played = true,
        empty: () => fail('empty'),
      );
      final second = videos.switchTo('other');
      final third = videos.switchTo('source');
      expect(tokens.map((v) => v.isCancelled), [true, true, false]);
      expect(requests.map((pair) => pair.$1), ['source', 'other', 'source']);
      requests.last.$2.complete(Success([b]));
      await third;
      requests.first.$2.complete(Success([a]));
      requests[1].$2.complete(const Failure('ignored'));
      await Future.wait([first, second]);
      expect(played, isFalse);
      expect(videos.removeRows((item) => identical(a, item)), 0);
      expect(videos.loadingState.value.data, [b]);
    },
  );
  test(
    'a different player or a disposed page cannot receive delayed autoplay',
    () async {
      final loaded = videos.pageRead.pending!;
      var active = true;
      videos.playFirst(
        active: () => active,
        play: (_) => fail('inactive'),
        empty: () => fail('inactive'),
      );
      active = false;
      requests.single.$2.complete(Success([a]));
      await loaded;
      final next = videos.switchTo('new');
      videos
        ..playFirst(
          active: () => true,
          play: (_) => fail('disposed'),
          empty: () => fail('disposed'),
        )
        ..dispose();
      requests.last.$2.complete(Success([b]));
      await next;
      expect(videos.disposed, isTrue);
      expect(tokens.last.isCancelled, isTrue);
    },
  );
  test(
    'an empty result triggers feedback and cannot replay the previous item',
    () async {
      final loaded = videos.pageRead.pending!;
      requests.single.$2.complete(const Success([]));
      await loaded;
      var feedback = 0;
      expect(
        videos.playFirst(
          active: () => true,
          play: (_) => fail('empty'),
          empty: () => feedback++,
        ),
        isFalse,
      );
      expect(feedback, 1);
    },
  );
}
