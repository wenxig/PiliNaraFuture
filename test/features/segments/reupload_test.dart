import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/segments/application/reupload.dart';
import 'package:pilinarafuture/features/video/presentation/description.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models_new/video/video_detail/desc_v2.dart';

const _id = 'aB2-4_67xZ9';
const _url = 'https://youtu.be/$_id';

final class _Offer {
  final lookup = Completer<LoadingState<String>>();
  final submission = Completer<LoadingState<String>>();
  final opened = <String>[];
  final submitted = <String>[];
  bool active = true;
  int reads = 0;
  List<DescV2> row() => [DescV2(type: 1, rawText: _url)];
  Future<void> pump(WidgetTester tester, List<DescV2> description) =>
      tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VideoDescription(
              items: description,
              onSeek: (_) {},
              launch: opened.add,
              reupload: () => Reupload(
                active: () => active,
                lookup: () {
                  reads++;
                  return lookup.future;
                },
                submit: (id) {
                  submitted.add(id);
                  return submission.future;
                },
              ),
            ),
          ),
        ),
      );
  Future<void> start(WidgetTester tester) async {
    await pump(tester, row());
    await tester.tap(find.byType(Text));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(reads, 1);
  }

  Future<void> click(WidgetTester tester, String key) async {
    await tester.tap(find.text(tr(key)));
    await tester.pumpAndSettle();
  }
}

void main() {
  testWidgets(
    'open the link before a slow lookup completes, with no second navigation',
    (tester) async {
      final offer = _Offer();
      await offer.start(tester);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.text(tr('reupload.bind')), findsNothing);
      await offer.click(tester, 'reupload.open');
      expect(offer.opened, [_url]);
      offer.lookup.complete(const Success(_id));
      await tester.pumpAndSettle();
      expect(offer.submitted, isEmpty);
      expect(offer.opened, hasLength(1));
      expect(find.byType(AlertDialog), findsNothing);
    },
  );
  testWidgets(
    'already bound videos can be opened but cannot be submitted again',
    (tester) async {
      final offer = _Offer()..lookup.complete(const Success(_id));
      await offer.start(tester);
      await tester.pumpAndSettle();
      expect(find.text(tr('reupload.connected', [_id])), findsOneWidget);
      expect(find.text(tr('reupload.bind')), findsNothing);
      await offer.click(tester, 'reupload.open');
      expect(offer.opened, [_url]);
      expect(offer.submitted, isEmpty);
    },
  );
  testWidgets('a changed part or a reused row invalidates a delayed decision', (
    tester,
  ) async {
    for (final sourceChanged in [true, false]) {
      final offer = _Offer();
      await offer.start(tester);
      if (sourceChanged) {
        offer.active = false;
      } else {
        await offer.pump(tester, offer.row());
      }
      offer.lookup.complete(const Failure('unbound', code: 404));
      await tester.pumpAndSettle();
      expect(find.text(tr('reupload.question', [_id])), findsOneWidget);
      await offer.click(tester, 'reupload.bind');
      expect(offer.submitted, isEmpty);
      expect(offer.opened, isEmpty);
      expect(offer.reads, 1);
    }
  });
  testWidgets(
    'lookup failure is explicit and back does not submit or navigate',
    (tester) async {
      final offer = _Offer();
      await offer.start(tester);
      offer.lookup.completeError(StateError('offline'));
      await tester.pumpAndSettle();
      expect(find.text(tr('reupload.unknown', [_id])), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(offer.submitted, isEmpty);
      expect(offer.opened, isEmpty);
    },
  );
  testWidgets(
    'only explicit confirmation submits, once, and old results do not resurface',
    (tester) async {
      final offer = _Offer()..lookup.complete(const Success('other'));
      await offer.start(tester);
      await tester.pumpAndSettle();
      final action = find.text(tr('reupload.bind'));
      await tester.tap(action);
      await tester.tap(action, warnIfMissed: false);
      await tester.pumpAndSettle();
      expect(offer.submitted, [_id]);
      expect(offer.opened, isEmpty);
      offer.active = false;
      offer.submission.completeError(StateError('unknown result'));
      await tester.pumpAndSettle();
      expect(find.byType(VideoDescription), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
