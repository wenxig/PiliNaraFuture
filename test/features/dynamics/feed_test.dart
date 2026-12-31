import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/features/dynamics/application/feed_pages.dart';
import 'package:pilinarafuture/features/dynamics/domain/visibility.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/dynamics/result.dart';

Map<String, dynamic> post(
  int mid, {
  String text = '',
  bool goods = false,
  Map<String, dynamic>? original,
}) => {
  'modules': <String, dynamic>{
    'module_author': <String, dynamic>{'mid': mid},
    'module_dynamic': <String, dynamic>{
      'desc': <String, dynamic>{'text': text},
      if (goods)
        'additional': <String, dynamic>{'type': 'ADDITIONAL_TYPE_GOODS'},
    },
  },
  'orig': ?original,
};

DynamicsDataModel page(String? cursor, {bool visible = false}) =>
    DynamicsDataModel.fromJson({
      'items': [post(7)],
      'has_more': true,
      'offset': cursor,
    }, include: (_) => visible);

void main() {
  test('explicit blocks win before exemptions and author channels skip feed filters', () {
    final rules = DynamicVisibility(
      blocked: const {1},
      allowed: const {1, 2},
      temporary: const {2, 3},
      patterns: [RegExp('hidden')],
      removeGoods: true,
    );
    final raw = [
      post(1),
      post(2, text: 'hidden'),
      post(3),
      post(4, original: post(9, text: 'hidden')),
      post(5, original: post(9, goods: true)),
      post(6),
    ];
    final feed = DynamicsDataModel.fromJson({
      'items': raw,
    }, include: rules.allows);
    expect(feed.items!.map((i) => i.modules.moduleAuthor!.mid), [2, 6]);
    const channel = DynamicVisibility(
      authorChannel: true,
      blocked: {1},
      temporary: {3},
    );
    final author = DynamicsDataModel.fromJson({
      'items': raw,
    }, include: channel.allows);
    expect(author.items, hasLength(raw.length));
  });

  test('filtered pages advance to the first visible result', () async {
    final calls = <String?>[];
    final result = await loadDynamicPages(null, (cursor) async {
      calls.add(cursor);
      return Success(page(cursor == null ? 'a' : 'b', visible: cursor == 'b'));
    });
    expect(calls, [null, 'a', 'b']);
    expect(result.data.items, hasLength(1));
    expect(result.data.hasMore, isTrue);
  });

  test(
    'empty, duplicate and backwards cursors terminate without a second request',
    () async {
      for (final cursor in [null, '', 'a', 'start']) {
        final calls = <String?>[];
        final result = await loadDynamicPages('start', (offset) async {
          calls.add(offset);
          return Success(page(offset == 'start' ? 'a' : cursor));
        });
        expect(calls, ['start', 'a']);
        expect(result.data.hasMore, isFalse);
        expect(result.data.loadNext, isFalse);
      }
    },
  );

  test('propagates the next error without retrying a failed page', () async {
    const failure = Failure('not available', code: 404);
    final result = await loadDynamicPages(
      null,
      (offset) async => offset == null ? Success(page('next')) : failure,
    );
    expect(result, same(failure));
  });
}
