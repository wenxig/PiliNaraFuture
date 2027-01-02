import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/application/previews.dart';
import 'package:pilinarafuture/models/video_reply_preview.dart';
import 'package:pilinarafuture/observability/report.dart';

typedef _Result = LoadingState<VideoReplyPreview?>;

void main() {
  const preview = VideoReplyPreview(text: 'current');
  late SearchPreviews cache;
  late List<({int aid, CancelToken token, Completer<_Result> result})> pending;
  late List<CacheAccess> counted;
  setUp(() {
    counted = [];
    pending = [];
    cache = SearchPreviews(
      capacity: 2,
      record: counted.add,
      read: (aid, token) {
        final result = Completer<_Result>();
        pending.add((aid: aid, token: token, result: result));
        return result.future;
      },
    );
  });
  tearDown(() => cache.close());

  test(
    'joins in-flight requests and caches both previews and confirmed absence',
    () async {
      expect(await cache.forVideo(0), isNull);
      final first = cache.forVideo(1);
      expect(cache.forVideo(1), same(first));
      final absent = cache.forVideo(2);
      pending[1].result.complete(const Success(null));
      pending[0].result.complete(const Success(preview));
      expect(await first, same(preview));
      expect(await absent, isNull);
      expect(cache.forVideo(2), same(absent));
      expect(cache.forVideo(1), same(first));
      expect(counted, <CacheAccess>[.miss, .shared, .miss, .hit, .hit]);
      expect(pending, hasLength(2));
    },
  );

  test('access changes the next eviction and old responses cannot remove replacements', () async {
    final first = cache.forVideo(1);
    final second = cache.forVideo(2);
    expect(cache.forVideo(1), same(first));
    final third = cache.forVideo(3);
    expect(pending[1].token.isCancelled, isTrue);
    expect(pending[0].token.isCancelled, isFalse);
    expect(await second, isNull);
    final again = cache.forVideo(2);
    expect(await first, isNull);
    pending[1].result.complete(const Success(VideoReplyPreview(text: 'stale')));
    pending[3].result.complete(const Success(preview));
    expect(await again, same(preview));
    expect(cache.forVideo(2), same(again));
    cache.close();
    expect(pending[2].token.isCancelled, isTrue);
    expect(await third, isNull);
    expect(await cache.forVideo(1), isNull);
    expect(pending.map((item) => item.aid), [1, 2, 3, 2]);
  });

  test(
    'errors can retry and invalidation detaches even an uncancellable response',
    () async {
      final first = cache.forVideo(9);
      pending[0].result.complete(const Failure('offline'));
      expect(await first, isNull);
      final retry = cache.forVideo(9);
      pending[1].result.completeError(StateError('offline'));
      expect(await retry, isNull);
      final old = cache.forVideo(9);
      cache.clear();
      expect(await old, isNull);
      expect(pending[2].token.isCancelled, isTrue);
      final current = cache.forVideo(9);
      pending[2].result.complete(const Failure('late'));
      pending[3].result.complete(const Success(preview));
      expect(await current, same(preview));
      expect(cache.forVideo(9), same(current));
    },
  );
}
