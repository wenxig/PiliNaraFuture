import 'package:canvas_danmaku/canvas_danmaku.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/danmaku/metadata.dart';
import 'package:pilinarafuture/features/danmaku/rendering/presenter.dart';
import 'package:pilinarafuture/features/danmaku/rendering/special.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/danmaku/record.dart';
import 'package:pilinarafuture/models/user/danmaku_rule.dart';

void main() {
  test('replay keeps distinct occurrences, merged counts, self exemption, rules and recall state', () {
    final metadata = <String, VideoDanmaku>{};
    final presenter = DanmakuPresenter(
      (e) => metadata.putIfAbsent(
        e.idStr,
        () => VideoDanmaku(
          cid: 1,
          id: int.parse(e.idStr),
          account: 0,
          mid: e.midHash,
        ),
      ),
    );
    final items = [
      for (var i = 1; i <= 5; i++)
        DanmakuElem(
          idStr: '$i',
          midHash: '$i',
          content: 'identical',
          progress: 50,
          isSelf: i == 3,
          mode: i == 2 ? 6 : 1,
          weight: i == 5 ? 1 : 6,
          count: 12,
          fontsize: 18,
          color: 0x00ff00,
        ),
      DanmakuElem(idStr: '6', mode: 7, weight: 6, content: 'invalid'),
    ];
    final filter = RuleFilter([], [], ['3', '4']);
    List<TimedDanmaku<DanmakuExtra>> render({bool monochrome = false}) =>
        presenter
            .prepare(
              items,
              style: (
                position: 2,
                markThreshold: 2,
                enlargeThreshold: 2,
                logBase: 1,
              ),
              filter: filter,
              minWeight: 4,
              blockColorful: monochrome,
              showVip: false,
            )
            .toList();
    final before = render();
    expect(before.map((cue) => cue.key).toSet(), hasLength(3));
    expect(before.first.content.count, 12);
    expect(before.first.content.countPosition, DanmakuCountPosition.tail);
    expect(before.first.content.fontScale, greaterThan(1));
    expect(before.first.content.isSmall, isTrue);
    expect(before[1].content.reverse, isTrue);
    expect(before.last.content.selfSend, isTrue);
    expect(render().first.content, same(before.first.content));
    metadata['1']!.markRecalled();
    filter.addUid('2');
    expect(render().single.content, same(before.last.content));
    expect(
      render(monochrome: true).single.content.color.toARGB32(),
      0xffffffff,
    );
  });

  test('advanced paths retain delay, easing and position on either side of a turn', () {
    final raw = DanmakuElem(
      mode: 7,
      fontsize: 24,
      content:
          '[0,0,"0-1",65,"path",0,0,1,1,2000,500,0,"",0,"M0,0L672,0L672,438"]',
      progress: 100,
    );
    final item = decodeSpecial<void>(raw)!;
    expect(specialEndMs(raw), 65100);
    expect(item.relativeAt(500).distance, 0);
    expect(item.relativeAt(1000).dx, closeTo(.5, .001));
    expect(item.relativeAt(1500).dx, closeTo(1, .001));
    expect(item.relativeAt(2000).dy, closeTo(.5, .001));
    expect(item.relativeAt(3000).dy, closeTo(1, .001));
    expect(item.relativeAt(600).dx, closeTo(.1, .001));
    raw.content = '[0,0,"1-1",3,"short"]';
    expect(decodeSpecial<void>(raw)!.duration, 3000);
    raw.content = '[]';
    expect(decodeSpecial<void>(raw), isNull);
    expect(specialEndMs(raw), isNull);
  });
}
