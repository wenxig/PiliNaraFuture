import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/pages/common/publish/common_text_pub_page.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';
import 'package:pilinarafuture/storage/boxes.dart';

class _Composer extends CommonTextPubPage {
  const _Composer({super.key, super.onSave}) : super(initialValue: 'draft');
  @override
  State<_Composer> createState() => _ComposerState();
}

class _ComposerState extends CommonTextPubPageState<_Composer> {
  final posts = <Completer<void>>[];
  @override
  Future<void> onPublish() => onCustomPublish();
  @override
  Future<void> onCustomPublish({List? pictures}) {
    posts.add(Completer<void>());
    return posts.last.future;
  }

  @override
  Widget build(BuildContext context) => Material(
    child: TextField(focusNode: focusNode, controller: editController),
  );
}

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });
  testWidgets(
    'focus waits for the real transition and is cancelled by an early pop',
    (tester) async {
      await tester.pumpWidget(const MaterialApp(home: Scaffold()));
      final page = tester.element(find.byType(Scaffold));
      final nav = Navigator.of(page);
      for (final finish in [false, true]) {
        final key = GlobalKey<_ComposerState>();
        nav.push(
          PublishRoute<void>(
            transitionDuration: const Duration(milliseconds: 700),
            pageBuilder: (_, _, _) => _Composer(key: key),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 420));
        expect(key.currentState!.focusNode.hasFocus, isFalse);
        if (finish) {
          await tester.pumpAndSettle();
          expect(key.currentState!.focusNode.hasFocus, isTrue);
        }
        nav.pop();
        await tester.pumpAndSettle();
        expect(key.currentState, isNull);
        expect(tester.takeException(), isNull);
      }
    },
  );

  testWidgets(
    'keyboard, button and alternate send share one attempt, allowing retry after failure',
    (tester) async {
      final key = GlobalKey<_ComposerState>();
      final drafts = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          home: _Composer(key: key, onSave: drafts.add),
        ),
      );
      final editor = key.currentState!;
      final pending = editor.submit();
      editor.onSubmitted('draft');
      await editor.publishOnce(() => fail('duplicate submission'));
      expect(editor.canSubmit, isFalse);
      expect(editor.posts, hasLength(1));
      editor.posts.first.completeError(StateError('rejected'));
      await expectLater(pending, throwsStateError);
      expect(editor.canSubmit, isTrue);
      final retry = editor.submit();
      await tester.pumpWidget(const SizedBox());
      editor.posts.last.complete();
      await retry;
      expect(drafts, ['draft']);
      expect(tester.takeException(), isNull);
    },
  );
}
