import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/composer.dart';
import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/live/presentation/chat_draft.dart';
import 'package:pilinarafuture/models_new/live/live_emote/emoticon.dart';
import 'package:pilinarafuture/pages/common/publish/common_rich_text_pub_page.dart';
import 'package:pilinarafuture/pages/common/publish/publish_route.dart';
import 'package:pilinarafuture/pages/live_emote/view.dart';
import 'package:pilinarafuture/pages/live_room/send_danmaku/view.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
  });
  test('drafts isolate room and actor changes and overlapping routes', () {
    final draft = LiveChatDraft();
    final a = Object(), b = Object();
    int room = 1;
    Object actor = a;
    ChatEditor open() {
      final target = room;
      final owner = actor;
      return draft.begin(
        room,
        actor,
        active: () => room == target && actor == owner,
      );
    }

    final first = open();
    const item = RichTextItem('old');
    final original = [item];
    first.save(original);
    original[0] = const RichTextItem('unsaved');
    final second = open();
    expect(second.initial!.single.text, 'old');
    first.save([]);
    second.initial![0] = const RichTextItem('editing');
    expect(open().initial!.single.text, 'old');
    final pending = open();
    actor = b;
    expect(pending.active(), isFalse);
    pending.save([item]);
    expect(open().initial, isNull);
    open().save([item]);
    room = 2;
    expect(open().initial, isNull);
    room = 1;
    expect(open().initial, isNull);
  });
  for (final direct in [true, false]) {
    testWidgets('pending send leaves current draft intact, emote=$direct', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: FlutterSmartDialog.init(),
          home: const Scaffold(body: Text('room')),
        ),
      );
      final page = tester.element(find.byType(Scaffold));
      final draft = LiveChatDraft();
      final actor = Object();
      final editor = draft.begin(
        42,
        actor,
        active: () => true,
        initial: const [
          RichTextItem(
            '@test ',
            rawText: '123',
            type: .at,
            id: '456',
          ),
          RichTextItem('draft'),
        ],
      );
      final sent = <LiveMessage>[];
      final receipt = Completer<LoadingState<void>>();
      final nav = Navigator.of(page)
        ..push(
          PublishRoute<void>(
            pageBuilder: (_, _, _) => LiveSendDmPanel(
              roomId: 42,
              editor: editor,
              autofocus: false,
              send: (message) {
                sent.add(message);
                return receipt.future;
              },
            ),
          ),
        );
      await tester.pumpAndSettle();
      final input = tester.state<CommonRichTextPubPageState<LiveSendDmPanel>>(
        find.byType(LiveSendDmPanel),
      );
      final panel =
          (input.customPanel as DecoratedBox).child! as LiveEmotePanel;
      void emote() => panel.onSendEmoticonUnique(
        Emoticon.fromJson({'emoticon_unique': 'special'}),
      );
      if (direct) {
        emote();
      } else {
        await tester.tap(find.byType(FilledButton));
      }
      emote();
      input.onSubmitted('draft');
      await tester.pump();
      expect(
        sent.single,
        direct
            ? (text: 'special', replyMid: 0, replyId: '', emote: true)
            : (text: 'draft', replyMid: 123, replyId: '456', emote: false),
      );
      if (!direct) {
        final old = input.editController.items.last;
        input.editController.replace(
          old.start,
          old.end,
          const RichTextItem('next'),
        );
      }
      receipt.complete(const Success(null));
      await tester.pump();
      expect(find.byType(LiveSendDmPanel), findsOneWidget);
      unawaited(SmartDialog.dismiss(status: SmartStatus.allToast));
      nav.pop();
      await tester.pumpAndSettle();
      final saved = draft.begin(42, actor, active: () => true).initial;
      expect(saved!.last.text, direct ? 'draft' : 'next');
      expect(tester.takeException(), isNull);
    });
  }
}
