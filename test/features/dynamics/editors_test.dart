import 'dart:async';

import 'package:dio/dio.dart' show CancelToken;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/dynamics/presentation/editors.dart';
import 'package:pilinarafuture/features/dynamics/presentation/reserve.dart';
import 'package:pilinarafuture/features/dynamics/presentation/vote.dart';
import 'package:pilinarafuture/models/dynamics/vote_model.dart';
import 'package:pilinarafuture/models_new/dynamic/dyn_reserve_info/data.dart';

void main() {
  test(
    'uploads stay with their option across deletion and replacement',
    () async {
      final uploads =
          <String, (CancelToken, Completer<LoadingState<String>>)>{};
      final editor =
          VoteEditor(
              null,
              upload: (name, token) {
                final result = Completer<LoadingState<String>>();
                uploads[name] = (token, result);
                return result.future;
              },
            )
            ..start()
            ..addChoice();
      final a = editor.options.first;
      final b = editor.options[1];
      final c = editor.options.last;
      final first = editor.uploadImage(a, 'a');
      final second = editor.uploadImage(b, 'b');
      final third = editor.uploadImage(c, 'c');
      editor.removeChoice(a);
      expect(uploads['a']!.$1.isCancelled, isTrue);
      final replacement = editor.uploadImage(b, 'b2');
      expect(uploads['b']!.$1.isCancelled, isTrue);
      uploads['a']!.$2.complete(const Success('deleted'));
      uploads['b']!.$2.complete(const Success('old'));
      await Future.wait([first, second]);
      expect(b.uploading.value, isTrue);
      uploads['b2']!.$2.complete(const Success('new'));
      expect(await replacement, isNull);
      expect(b.image.value, 'new');
      expect(b.uploading.value, isFalse);
      editor.dispose();
      expect(uploads['c']!.$1.isCancelled, isTrue);
      uploads['c']!.$2.complete(const Failure('ignored'));
      expect(await third, isNull);
      expect(c.image.value, isEmpty);
    },
  );

  test(
    'save takes one snapshot, ignores double taps and clamps removed choices',
    () async {
      final writes = <VoteInfo>[];
      final ack = Completer<LoadingState<int?>>();
      final editor = VoteEditor(
        null,
        publisher: () => 10,
        save: (draft) {
          writes.add(draft);
          return ack.future;
        },
      )..start();
      addTearDown(editor.dispose);
      editor
        ..title.value = 'first'
        ..addChoice()
        ..choiceCnt.value = 3;
      editor.removeChoice(editor.options[1]);
      expect(editor.choiceCnt.value, 2);
      editor.removeChoice(editor.options.first);
      expect(editor.options.length, 2);
      expect(editor.canSubmit, isFalse);
      editor.options.first.caption.value = 'a';
      editor.options.last.caption.value = 'b';
      editor.type.value = 1;
      expect(editor.canSubmit, isFalse);
      for (final choice in editor.options) {
        choice.image.value = 'pic';
      }
      expect(editor.canSubmit, isTrue);
      final saved = editor.submit();
      expect(await editor.submit(), isNull);
      editor.title.value = 'later';
      editor.options.first.caption.value = 'other';
      expect(writes.single.title, 'first');
      expect(writes.single.options.first.optDesc, 'a');
      expect(writes.single.votePublisher, 10);
      ack.complete(const Success(22));
      expect((await saved)?.data.voteId, 22);
      expect(editor.busy.value, isFalse);
    },
  );

  test(
    'load cannot partially apply an invalid vote or overwrite a disposed form',
    () async {
      final first = VoteEditor(
        3,
        load: (_) async => Success(VoteInfo(title: 'incomplete', options: [])),
      )..start();
      expect((await first.load())?.kind, FailureKind.malformed);
      expect(first.title.value, isEmpty);
      first.dispose();
      final result = Completer<LoadingState<ReserveInfoData>>();
      final editor = ReservationEditor(8, load: (_) => result.future)..start();
      final load = editor.load();
      expect(editor.busy.value, isTrue);
      editor.dispose();
      result.complete(
        Success(ReserveInfoData(title: 'older', livePlanStartTime: 1234)),
      );
      await load;
      expect(editor.title.value, isEmpty);
    },
  );

  test(
    'reservation retry preserves the form, edit ID and sent fields',
    () async {
      var count = 0;
      final editor = ReservationEditor(
        8,
        load: (id) async => Success(
          ReserveInfoData(id: id, title: 'event', livePlanStartTime: 12345),
        ),
        save: (draft) async {
          expect(draft, (id: 8, title: 'event', startTime: 12345, subType: 1));
          if (++count == 1) return const Failure('offline');
          return const Success(null);
        },
      )..start();
      addTearDown(editor.dispose);
      expect(await editor.load(), isNull);
      editor.subType.value = 1;
      expect(await editor.submit(), isA<Failure>());
      final confirmed = (await editor.submit())!.data;
      expect(confirmed.id, 8);
      expect(confirmed.title, 'event');
    },
  );

  testWidgets('standalone forms validate edits without a global controller', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 980);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: CreateVotePage()));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(4));
    for (final index in [0, 2, 3]) {
      await tester.enterText(fields.at(index), 'value $index');
      await tester.pump();
    }
    expect(
      tester.widgetList<FilledButton>(find.byType(FilledButton)).last.onPressed,
      isNotNull,
    );
    await tester.pumpWidget(const MaterialApp(home: CreateReservePage()));
    await tester.pumpAndSettle();
    expect(fields, findsOneWidget);
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNull,
    );
    await tester.enterText(fields, 'event');
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    expect(tester.takeException(), isNull);
  });
}
