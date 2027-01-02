import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/video_card/statistics.dart';
import 'package:pilinarafuture/common/widgets/video_card/video_card_v.dart';
import 'package:pilinarafuture/common/widgets/video_popup_menu.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/stat_type.dart';
import 'package:pilinarafuture/design/style.dart';

import '../../../tool/performance/fixtures.dart'
    show openFixtureStorage, closeFixtureStorage;
import '../../features/discovery/fixtures.dart';

void main() {
  setUpAll(openFixtureStorage);
  tearDownAll(closeFixtureStorage);
  testWidgets(
    'long badges preserve author, separate popup target and the two-line title across text scales',
    (t) async {
      final row = video(777)
        ..title = 'Very long title ' * 8
        ..isFollowed = true
        ..rcmdReason = 'Very long recommendation ' * 5;
      row.owner.name = 'Author name';
      for (final scale in [1.0, 1.5, 2.0, 2.5]) {
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: 168,
                    height: 168 / Style.aspectRatio + 90 * scale,
                    child: VideoCardV(videoItem: row),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pump();
        expect(t.takeException(), isNull);
        final menu = t.getRect(find.byType(VideoPopupMenu));
        final owner = t.getRect(find.text('Author name'));
        final paragraph = t.renderObject<RenderParagraph>(
          find.text(row.rcmdReason!),
        );
        expect(
          paragraph.getBoxesForSelection(
            const TextSelection(baseOffset: 0, extentOffset: 1),
          ),
          isNotEmpty,
        );
        expect(owner.width, greaterThan(28));
        expect(owner.right, lessThanOrEqualTo(menu.left));
        expect(t.widget<Text>(find.text(row.title)).maxLines, 2);
        expect(
          t.widget<Text>(find.text(row.rcmdReason!)).overflow,
          TextOverflow.ellipsis,
        );
        expect(
          t.getRect(find.text(row.rcmdReason!)).right,
          lessThanOrEqualTo(owner.left),
        );
        expect(menu.size, const Size.square(29));
        final icon = find.byIcon(Icons.more_vert_outlined);
        expect(t.getCenter(icon), menu.center);
        expect(
          t.getSemantics(icon),
          isSemantics(
            label: MaterialLocalizations.of(t.element(icon)).showMenuTooltip,
            isButton: true,
            isEnabled: true,
            hasTapAction: true,
          ),
        );
        final card = t.widget<InkWell>(find.byType(InkWell).first);
        expect(card.onLongPress, isNotNull);
        expect(card.onTap, isNotNull);
      }
    },
  );
  testWidgets('menu opens independently from the card and dismisses', (
    t,
  ) async {
    final row = video(778);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 168,
              height: 210,
              child: VideoCardV(videoItem: row),
            ),
          ),
        ),
      ),
    );
    final menu = t.getRect(find.byType(VideoPopupMenu));
    await t.tapAt(menu.topLeft + const Offset(2, 2));
    await t.pumpAndSettle();
    expect(find.text(row.bvid!), findsOneWidget);
    await t.tapAt(const Offset(5, 5));
    await t.pumpAndSettle();
    expect(find.text(row.bvid!), findsNothing);
    expect(find.byType(VideoCardV), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'play and comment counts share a paragraph with audible text, picture cards omit comments',
    (t) async {
      const views = 123;
      const count = 345;
      for (final show in [true, false]) {
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: VideoStatistics(
                views: views,
                danmaku: count,
                showDanmaku: show,
                published: '11-23',
              ),
            ),
          ),
        );
        final paragraphs = find.descendant(
          of: find.byType(VideoStatistics),
          matching: find.byType(RichText),
        );
        expect(paragraphs, findsOneWidget);
        final text = t.widget<RichText>(paragraphs).text;
        final spoken = text.toPlainText();
        expect(spoken, contains(StatType.play.label));
        expect(spoken, contains('123'));
        expect(spoken.contains(StatType.danmaku.label), show);
        expect(spoken.contains('345'), show);
        expect(spoken, contains('11-23'));
        expect(
          spoken,
          isNot(
            contains(String.fromCharCode(StatType.play.iconData.codePoint)),
          ),
        );
        expect(
          find.bySemanticsLabel(RegExp(RegExp.escape(StatType.play.label))),
          findsOneWidget,
        );
      }
    },
  );
  testWidgets(
    'logical image hints ignore unbounded dimensions and never ask for zero physical pixels',
    (t) async {
      await t.pumpWidget(const MaterialApp(home: SizedBox.shrink()));
      final context = t.element(find.byType(Navigator));
      expect(0.cacheSize(context), isNull);
      expect(double.infinity.cacheSize(context), isNull);
      expect(double.nan.cacheSize(context), isNull);
      expect(0.001.cacheSize(context), 1);
    },
  );
}
