import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/image/network_img_layer.dart';
import 'package:pilinarafuture/common/widgets/video_card/statistics.dart';
import 'package:pilinarafuture/common/widgets/video_card/video_card_v.dart';
import 'package:pilinarafuture/common/widgets/video_popup_menu.dart';
import 'package:pilinarafuture/design/image_dimensions.dart';
import 'package:pilinarafuture/design/stat_type.dart';
import 'package:pilinarafuture/design/style.dart';
import 'package:pilinarafuture/models/common/badge_type.dart';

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
        expect(
          find.descendant(
            of: find.byType(VideoCardV),
            matching: find.byType(Material),
          ),
          findsOneWidget,
        );
        final cardBounds = t.getRect(
          find.descendant(
            of: find.byType(VideoCardV),
            matching: find.byType(Material),
          ),
        );
        expect(menu.right, cardBounds.right);
        expect(menu.bottom, cardBounds.bottom + 2);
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
  testWidgets(
    'pre-sized covers follow fractional widths, themed margins and RTL without per-card layout builders',
    (t) async {
      final row = video(779)
        ..isFollowed = true
        ..rcmdReason = '推荐';
      for (final (width, margin) in <(double, EdgeInsetsGeometry?)>[
        (168, null),
        (230.5, EdgeInsets.zero),
        (192.5, const EdgeInsetsDirectional.fromSTEB(3, 0, 9, 0)),
      ]) {
        for (final direction in TextDirection.values) {
          await t.pumpWidget(
            MaterialApp(
              theme: ThemeData(cardTheme: CardThemeData(margin: margin)),
              home: Scaffold(
                body: Directionality(
                  textDirection: direction,
                  child: Center(
                    child: SizedBox(
                      width: width,
                      height: width / Style.aspectRatio + 90,
                      child: VideoCardV(videoItem: row, tileWidth: width),
                    ),
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          final root = find.byType(VideoCardV);
          expect(
            find.descendant(of: root, matching: find.byType(LayoutBuilder)),
            findsNothing,
          );
          final cover = find.byType(NetworkImgLayer);
          final widthInCard =
              width - (margin ?? const EdgeInsets.all(4)).horizontal;
          final expected = Size(widthInCard, widthInCard / Style.aspectRatio);
          expect(t.getSize(cover), expected);
          final image = t.widget<NetworkImgLayer>(cover);
          expect(Size(image.width, image.height), expected);
          final menu = t.getRect(find.byType(VideoPopupMenu));
          expect(menu.right, t.getRect(cover).right);
          expect(
            t.getCenter(find.byIcon(Icons.more_vert_outlined)),
            menu.center,
          );
          expect(t.takeException(), isNull);
        }
      }
    },
  );

  testWidgets('filled and outlined badges keep the same text insets', (
    t,
  ) async {
    for (final padding in [null, const EdgeInsets.fromLTRB(2, 4, 6, 8)]) {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              crossAxisAlignment: .start,
              children: [
                for (final type in PBadgeType.values)
                  PBadge(
                    text: type.name,
                    type: type,
                    padding: padding,
                    isStack: false,
                  ),
              ],
            ),
          ),
        ),
      );
      final requested =
          padding ?? const EdgeInsets.symmetric(vertical: 2, horizontal: 3);
      for (final type in PBadgeType.values) {
        final label = find.text(type.name);
        final rect = t.getRect(
          find.ancestor(of: label, matching: find.byType(PBadge)),
        );
        final text = t.getRect(label);
        expect(text.left - rect.left, requested.left + 1);
        expect(text.top - rect.top, requested.top + 1);
        expect(rect.right - text.right, requested.right + 1);
        expect(rect.bottom - text.bottom, requested.bottom + 1);
      }
    }
  });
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
