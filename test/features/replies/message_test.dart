import 'dart:typed_data';

import 'package:fixnum/fixnum.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/text_more/text_more.dart';
import 'package:pilinarafuture/features/replies/application/message.dart';
import 'package:pilinarafuture/features/replies/presentation/appearance.dart';
import 'package:pilinarafuture/features/replies/presentation/body.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show Content, Emote, ReplyControl, Topic, Url, Url_Extra;
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  test('longest literal, emotes, mentions, topics, vote, links and repeated metadata', () {
    final content =
        Content(
            message: 'x@alice @ali #a.b# [*] {vote:32} 1：23:05 av21 av21 https://example.com/66',
          )
          ..atNameToMid.addAll({'ali': Int64.ONE, 'alice': Int64(2)})
          ..emotes.addAll({'[*]': Emote(), '': Emote()})
          ..topics['a.b'] = Topic()
          ..urls.addAll({'': Url(), 'av21': Url()});
    final tokens = ReplyMessage.parse(content);
    expect(tokens.map((t) => t.$2).join(), content.message);
    expect(tokens.where((p) => p.$1 != ReplyPart.plain), [
      (ReplyPart.mention, '@alice'),
      (ReplyPart.mention, '@ali'),
      (ReplyPart.topic, '#a.b#'),
      (ReplyPart.emote, '[*]'),
      (ReplyPart.vote, '{vote:32}'),
      (ReplyPart.timestamp, '1：23:05'),
      (ReplyPart.reference, 'av21'),
      (ReplyPart.url, 'https://example.com/66'),
    ]);
    expect(ReplyMessage.seconds('1：23:05'), 4985);
  });
  test(
    'plain digits stay together, out-of-range time links cannot jump or throw',
    () {
      for (final text in ['', 'no links 12345', 'before: 12345 6789']) {
        expect(ReplyMessage.parse(Content(message: text)), [
          (ReplyPart.plain, text),
        ]);
      }
      final huge = '9' * 20000;
      expect(ReplyMessage.seconds('$huge:00'), isNull);
      expect(
        ReplyMessage.parse(Content(message: '$huge:00')).single.$1,
        ReplyPart.timestamp,
      );
    },
  );

  testWidgets(
    'one settings projection updates mounted text, badges and native rich links',
    (tester) async {
      await tester.runAsync(() async {
        localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
      });
      addTearDown(Hive.close);
      var builds = 0;
      final content = Content(message: 'topic')
        ..urls['topic'] = Url(
          title: 'Search',
          extra: Url_Extra(isWordSearch: true),
        );
      await tester.pumpWidget(
        MaterialApp(
          home: ReplyDisplay.scope(
            Scaffold(
              body: Column(
                children: [
                  Builder(
                    builder: (context) {
                      builds++;
                      return Text('medals=${ReplyDisplay.of(context).medals}');
                    },
                  ),
                  ReplyBody(
                    content: content,
                    control: ReplyControl(),
                    topLevel: true,
                    vote: (_, _) {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      TextMore body() => tester.widget<TextMore>(find.byType(TextMore));
      expect(body().maxLines, 6);
      expect(body().textSpan!.toPlainText(), 'Search');
      expect(find.text('medals=true'), findsOneWidget);
      final start = builds;
      Future<void> change(List<Change> values) async {
        await tester.runAsync(() => prefs.writeAll(values));
        await tester.pump();
      }

      await change([K.saveReply.to(false)]);
      expect(builds, start);
      await change([
        K.replyLengthLimit.to(0),
        K.enableWordRe.to(false),
        K.showMedal.to(false),
      ]);
      expect(body().maxLines, isNull);
      expect(body().textSpan!.toPlainText(), 'topic');
      expect(find.text('medals=false'), findsOneWidget);
      expect(builds, start + 1);
      await change([
        K.replyLengthLimit.clear,
        K.enableWordRe.clear,
        K.showMedal.clear,
      ]);
      expect(body().maxLines, 6);
      expect(body().textSpan!.toPlainText(), 'Search');
      await tester.pumpWidget(const SizedBox());
      await change([K.replyLengthLimit.to(8)]);
      expect(tester.takeException(), isNull);
    },
  );
}
