import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/features/video/application/description.dart';
import 'package:pilinarafuture/features/video/presentation/description.dart';
import 'package:pilinarafuture/features/video/presentation/summary_panel.dart';
import 'package:pilinarafuture/models_new/video/video_ai_conclusion/model_result.dart';
import 'package:pilinarafuture/models_new/video/video_detail/desc_v2.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';

const _id = 'aB2-4_67xZ9';
const _url = 'https://youtu.be/$_id';

List<DescV2> _description(String text) => [DescV2(type: 1, rawText: text)];

void main() {
  test('tokens preserve server text and resolve hours, mentions and valid IDs', () {
    const raw =
        'part 2，1：23:45 00:33 av123 BV1xx411c7mD https://site.test/av123?t=01:20';
    final parts = descriptionParts([
      ..._description(raw),
      DescV2(type: 2, rawText: 'up', bizId: 81),
      DescV2(type: 2, rawText: 'unknown'),
      DescV2(type: 3, rawText: '!'),
      DescV2(type: 1),
    ]).toList();
    expect(parts.map((p) => p.text).join(), '$raw@up@unknown!');
    expect(parts.whereType<Mention>().single.mid, 81);
    expect(parts.whereType<ChapterTime>().map((p) => p.position.inSeconds), [
      5025,
      33,
    ]);
    final videos = parts.whereType<VideoReference>().toList();
    expect(videos.map((p) => p.aid), [123, null]);
    expect(videos.map((p) => p.bvid), [null, 'BV1xx411c7mD']);
    expect(
      parts.whereType<DescriptionUrl>().single.text,
      'https://site.test/av123?t=01:20',
    );
  });
  test('bad IDs and overflowing time codes stay selectable with no action', () {
    final digits = '9' * 32768;
    final raw =
        '2026 BV1000000000 av0 av$digits $digits:00 9223372036854775807:02';
    final parts = descriptionParts(_description(raw)).toList();
    expect(parts.map((p) => p.text).join(), raw);
    expect(parts, everyElement(isA<DescriptionText>()));
    expect(DurationUtils.parseDuration(null), 0);
    expect(DurationUtils.parseDuration('0：90'), 90);
    expect(DurationUtils.parseDuration('1:02:03'), 3723);
    expect(() => DurationUtils.parseDuration('a:b'), throwsFormatException);
  });
  test('only complete ids hosted on YouTube may offer reupload sync', () {
    for (final url in [
      _url,
      'https://m.youtube.com/watch?x=3&v=$_id&t=2',
      'https://www.youtube.com/embed/$_id?start=33',
      'https://youtube.com/u/2/$_id',
      'https://youtube.com/shorts/$_id',
      'HTTP://YOUTUBE.COM/v/$_id',
      'https://youtube.com/live/$_id',
    ]) {
      expect(DescriptionUrl(url).youtubeId, _id, reason: url);
    }
    for (final url in [
      'https://notyoutube.com/watch?v=$_id',
      'https://example.net/?redirect=$_url',
      'https://youtube.com.example.org/watch?v=$_id',
      'https://youtube.com@example.org/watch?v=$_id',
      'https://x@youtu.be/$_id',
      'https://youtube.com/watch?v=%FF',
      '$_url-more',
      'https://youtu.be/tiny',
      'file://youtube.com/watch?v=$_id',
    ]) {
      expect(DescriptionUrl(url).youtubeId, isNull, reason: url);
    }
  });

  testWidgets(
    'a description seeks on tap and never finishes a discarded press',
    (tester) async {
      final seeks = <Duration>[];
      final urls = <String>[];
      Future<void> pump(String url) => tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: VideoDescription(
              items: _description(url),
              onSeek: seeks.add,
              reupload: () => null,
              launch: urls.add,
            ),
          ),
        ),
      );
      final text = find.byType(Text);
      await pump('00:15');
      await tester.tap(text);
      expect(seeks, [const Duration(seconds: 15)]);
      final down = await tester.startGesture(tester.getCenter(text));
      await pump(_url);
      await down.up();
      expect(seeks, hasLength(1));
      expect(urls, isEmpty);
      await tester.tap(text);
      expect(urls, [_url]);
    },
  );

  testWidgets('overview preserves partial rows and seek is opt-in', (
    tester,
  ) async {
    final seeks = <Duration>[];
    final item = AiConclusionResult.fromJson({
      'outline': [
        {
          'part_outline': [
            {'content': 'missing time'},
            {'timestamp': -1, 'content': 'invalid time'},
            {'timestamp': 0},
            {'timestamp': 75, 'content': 'seek'},
            <String, dynamic>{},
          ],
        },
      ],
    });
    Future<void> pump(bool active) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => AiConclusionPanel.buildContent(
              context,
              Theme.of(context),
              item,
              onSeek: active ? seeks.add : null,
            ),
          ),
        ),
      ),
    );
    await pump(true);
    for (final label in [
      'missing time',
      'invalid time',
      '00:00',
      '01:15 seek',
    ]) {
      expect(find.text(label, findRichText: true), findsOneWidget);
    }
    Future<void> tapTime() => tester.tapAt(
      tester.getTopLeft(find.text('01:15 seek', findRichText: true)) +
          const Offset(5, 10),
    );
    await tapTime();
    expect(seeks, [const Duration(seconds: 75)]);
    await pump(false);
    await tapTime();
    expect(seeks, hasLength(1));
    expect(tester.takeException(), isNull);
  });
}
