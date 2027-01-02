import 'dart:async';
import 'dart:typed_data';

import 'package:fixnum/fixnum.dart' show Int64;
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/audio/application/queue.dart';
import 'package:pilinarafuture/features/audio/presentation/queue_sheet.dart';
import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart';
import 'package:pilinarafuture/grpc/bilibili/pagination.pb.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });
  late AudioQueue queue;
  late DetailItem first, second, third;
  late List<AudioTrack> chosen;
  late ReadPlaylist read;
  DetailItem row(int id, {bool multipart = false}) => DetailItem(
    item: PlayItem(oid: Int64(id), itemType: 1),
    arc: BKArchive(title: 'track $id'),
    parts: [
      if (multipart)
        for (final part in [1, 2])
          BKArcPart(
            oid: Int64(id),
            subId: Int64(id * 10 + part),
            title: 'part $id-$part',
          ),
    ],
  );
  setUp(() {
    first = row(1);
    second = row(2, multipart: true);
    third = row(3, multipart: true);
    chosen = [];
    read = (_) async => Success(PlaylistResp(list: [first, second, third]));
    queue = AudioQueue(
      initial: AudioTrack(oid: Int64(2), subId: [Int64(21)], itemType: 1),
      read: (query) => read(query),
      present: (_) {},
      failed: (_) => fail('failed'),
    );
  });
  tearDown(() => queue.close());

  Future<void> open(WidgetTester tester, {bool reduced = true}) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    await queue.reload();
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () =>
                  showAudioQueue(context, queue: queue, choose: chosen.add),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'a reduced-motion queue follows the active part when earlier rows are removed',
    (tester) async {
      await open(tester);
      expect(find.text('part 2-1'), findsOneWidget);
      expect(find.byIcon(Icons.equalizer), findsOneWidget);
      expect(find.text('part 3-1'), findsNothing);
      await tester.tap(find.byTooltip(tr('audio.remove')).first);
      await tester.pumpAndSettle();
      expect(queue.window.peek().current, 0);
      expect(find.text('track 1'), findsNothing);
      await tester.tap(find.text('part 2-2'));
      await tester.pumpAndSettle();
      expect(find.text('track 2'), findsNothing);
      expect(chosen.single.part.toInt(), 22);
      expect(queue.current.part.toInt(), 21);
    },
  );

  testWidgets(
    'loading the next page preserves an expanded row and chooses the intended part',
    (tester) async {
      final page = Completer<LoadingState<PlaylistResp>>();
      int requests = 0;
      read = (query) async {
        if (query.cursor == null) {
          return Success(
            PlaylistResp(
              list: [first, second, third],
              paginationReply: PaginationReply(next: 'n'),
            ),
          );
        }
        expect(++requests, 1);
        return page.future;
      };
      await open(tester);
      await tester.tap(find.text('track 3'));
      await tester.pumpAndSettle();
      expect(requests, 1);
      page.complete(Success(PlaylistResp(list: [row(4)])));
      await tester.pumpAndSettle();
      expect(find.text('track 4'), findsOneWidget);
      await tester.tap(find.text('part 3-1'));
      await tester.pumpAndSettle();
      expect(chosen.single.oid.toInt(), 3);
      expect(chosen.single.part.toInt(), 31);
    },
  );

  testWidgets(
    'closing an animating sheet releases its scroll controller only after exit',
    (tester) async {
      await open(tester, reduced: false);
      await tester.tap(find.text('track 3'));
      await tester.pump(const Duration(milliseconds: 55));
      await tester.tap(find.text(tr('pages.audio.view.text_3fd47edc')));
      await tester.pump(const Duration(milliseconds: 15));
      queue.remove(first);
      await tester.pumpAndSettle();
      expect(find.text('track 3'), findsNothing);
      expect(chosen, isEmpty);
      expect(tester.takeException(), isNull);
    },
  );
}
