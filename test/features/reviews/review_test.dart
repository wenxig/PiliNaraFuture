import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/reviews/data/source.dart';
import 'package:pilinarafuture/features/reviews/presentation/stars.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/pgc_review_type.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_review/data.dart';
import 'package:pilinarafuture/pages/pgc_review/child/controller.dart';
import 'package:pilinarafuture/pages/pgc_review/post/view.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';

class _Reviews implements ReviewSource {
  @override
  bool current = true;
  List<int> ids = [5, 6];
  bool liked = false;
  final commands = <ShortReview>[];
  final actions = <ReviewAction>[];
  final saved = Completer<LoadingState<void>>();
  Completer<LoadingState<void>> changed = Completer();
  @override
  Future<LoadingState<void>> save(ShortReview review) {
    commands.add(review);
    return saved.future;
  }

  @override
  Future<LoadingState<void>> change(
    int mediaId,
    int reviewId,
    ReviewAction action,
  ) {
    actions.add(action);
    return changed.future;
  }

  @override
  Future<LoadingState<PgcReviewData>> read(
    int mediaId,
    PgcReviewType type,
    PgcReviewSortType sort,
    String? cursor,
  ) async => Success(
    PgcReviewData.fromJson({
      'list': [
        for (final id in ids)
          {
            'review_id': id,
            'score': 10,
            if (liked) 'stat': {'liked': 1, 'likes': 4},
          },
      ],
      'count': ids.length,
    }),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadChineseStrings);

  test('a late like or delete follows the same review after refresh', () async {
    final source = _Reviews();
    final list = PgcReviewController(type: .short, mediaId: 9, source: source)
      ..start();
    addTearDown(list.dispose);
    await list.queryData();
    final item = list.loadingState.value.data!.first;
    expect(item.score, 5);
    final liking = list.change(item, .like);
    expect(await list.change(item, .dislike), isNull);
    source
      ..liked = true
      ..ids = [6, 5];
    await list.onRefresh();
    source.changed.complete(const Success(null));
    await liking;
    expect(list.loadingState.value.data!.last.stat!.likes, 4);
    source.changed = Completer();
    final deleting = list.change(item, .delete);
    source.changed.complete(const Success(null));
    await deleting;
    expect(list.loadingState.value.data!.single.reviewId, 6);
    expect(list.count.value, 1);
    expect(source.actions, [ReviewAction.like, ReviewAction.delete]);
  });

  for (final reduced in [false, true]) {
    testWidgets(
      'a cancelled drag restores the previous rating at 180px, reduced=$reduced',
      (tester) async {
        int committed = 2;
        int? preview;
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: MediaQueryData(disableAnimations: reduced),
              child: Center(
                child: SizedBox(
                  width: 180,
                  child: StatefulBuilder(
                    builder: (_, rebuild) => ReviewStars(
                      stars: preview ?? committed,
                      onChanged: (value) => rebuild(() => committed = value),
                      onPreview: (value) => rebuild(() => preview = value),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        final left =
            tester.getCenter(find.byType(ReviewStars)) - const Offset(85, 0);
        final drag = await tester.startGesture(left);
        await drag.moveBy(const Offset(160, 0));
        await tester.pump();
        expect(preview, 5);
        await drag.cancel();
        await tester.pumpAndSettle();
        expect(preview, isNull);
        expect(committed, 2);
        final commit = await tester.startGesture(left);
        await commit.moveBy(const Offset(160, 0));
        await tester.pump();
        await commit.up();
        await tester.pumpAndSettle();
        expect(committed, 5);
        expect(preview, isNull);
        expect(tester.takeException(), isNull);
      },
    );
  }

  for (final id in <int?>[null, 99]) {
    testWidgets(
      'double tap captures 10 points once and dismissal cannot pop the host for review $id',
      (tester) async {
        final source = _Reviews();
        activeAccounts.apply({
          .main: LoginAccount(
            BiliCookieJar.fromJson({'DedeUserID': '17'}),
            null,
            null,
            null,
            'test',
          ),
        }, hasLogin: true);
        addTearDown(() => activeAccounts.restore([]));
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => editReview(
                    context,
                    name: 'Example',
                    mediaId: 1,
                    reviewId: id,
                    source: source,
                  ),
                  child: const Text('edit'),
                ),
              ),
            ),
          ),
        );
        await tester.tap(find.text('edit'));
        await tester.pumpAndSettle();
        final stars = find.byType(ReviewStars);
        await tester.tapAt(tester.getCenter(stars) + const Offset(100, 0));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'example');
        final button = find.byType(FilledButton);
        await tester.tap(button);
        await tester.tap(button);
        expect(source.commands.single.reviewId, id);
        expect(source.commands.single.score, 10);
        expect(source.commands.single.content, 'example');
        Navigator.of(tester.element(button)).pop();
        await tester.pumpAndSettle();
        source.saved.complete(const Success(null));
        await tester.pumpAndSettle();
        expect(find.text('edit'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
