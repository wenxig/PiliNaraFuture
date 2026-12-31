import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/articles/data/source.dart';
import 'package:pilinarafuture/models/common/reply/reply_sort_type.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';
import 'package:pilinarafuture/models_new/article/article_view/data.dart';
import 'package:pilinarafuture/pages/article/controller.dart';

class _Controller extends ArticleController {
  _Controller(ArticleSource source)
    : super(const {'type': 'read', 'id': '12'}, source: source);
  @override
  ReplySortType get prefSortType => .hot;
}

void main() {
  const entry = (id: '12', type: 'read');
  bool current() => true;
  DynamicItemModel fallback() => DynamicItemModel.fromOpusJson({
    'fallback': {'id': '12'},
  });
  ArticleViewData read() =>
      ArticleViewData.fromJson({'title': 'article', 'dyn_id_str': '37'});
  test('redirect and fallback visit each representation once', () async {
    final path = <String>[];
    final source = ArticleSource(
      redirect: (url) async {
        path.add(url);
        return 'https://www.bilibili.com/opus/37/?from=read';
      },
      opus: ({required opusId}) async {
        path.add('opus/$opusId');
        return Success(fallback());
      },
      article: ({required cvId}) async {
        path.add('read/$cvId');
        return Success(read());
      },
    );
    final doc = (await source.resolve(entry, current: current)).data;
    expect(path, ['https://www.bilibili.com/read/cv12/', 'opus/37', 'read/12']);
    expect(doc.article!.title, 'article');
    expect(doc.location, entry);
    expect(doc.subject, 12);
    expect(doc.opus, isNull);
  });
  test('untrusted redirect ignored, readable original survives incomplete optional data', () async {
    for (final extra in <LoadingState<DynamicItemModel>>[
      const Failure(null),
      Success(fallback()),
      Success(DynamicItemModel.fromOpusJson({})),
    ]) {
      final source = ArticleSource(
        redirect: (_) async => 'https://www.bilibili.com.other.example/opus/38',
        opus: ({required opusId}) async {
          expect(opusId, '37');
          return extra;
        },
        article: ({required cvId}) async => Success(read()),
      );
      final doc = (await source.resolve(entry, current: current)).data;
      expect(doc.location, entry);
      expect(doc.article!.title, 'article');
      expect(doc.replyType, 12);
    }
  });
  test('resolved opus preserves article metadata and the original numeric reply target', () async {
    final source = ArticleSource(
      redirect: (_) async => null,
      opus: ({required opusId}) async => Success(
        DynamicItemModel.fromOpusJson({
          'item': {
            'basic': {
              'comment_type': 11,
              'comment_id_str': '7300000000111222333',
            },
          },
        }),
      ),
      article: ({required cvId}) async => Success(read()),
    );
    final doc = (await source.resolve(entry, current: current)).data;
    expect(doc.location.url, 'https://www.bilibili.com/opus/37');
    expect(doc.subject, 7300000000111222333);
    expect(doc.article!.title, 'article');
    expect(doc.replyType, 11);
  });

  test('failed body retries once, disposal during redirect cannot fetch content or post history', () async {
    var fetches = 0;
    final redirects = <Completer<String?>>[];
    final controller = _Controller(
      ArticleSource(
        redirect: (_) {
          final gate = Completer<String?>();
          redirects.add(gate);
          return gate.future;
        },
        article: ({required cvId}) async {
          fetches++;
          return const Failure('offline');
        },
        opus: ({required opusId}) async => fail('inactive follow-up'),
      ),
    )..start();
    addTearDown(controller.dispose);
    final first = controller.queryData();
    expect(redirects, hasLength(1));
    expect(controller.url, entry.url);
    redirects.first.complete(null);
    await first;
    expect(controller.loadingState.peek(), const Failure('offline'));
    final next = controller.onReload();
    final pending = controller.queryData();
    expect(redirects, hasLength(2));
    controller.dispose();
    redirects.last.complete('https://www.bilibili.com/opus/25');
    await Future.wait([next, pending]);
    expect(fetches, 1);
    expect(controller.isLoaded.peek(), isFalse);
  });
}
