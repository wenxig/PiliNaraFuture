import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/application/drafts.dart';
import 'package:pilinarafuture/features/replies/presentation/playback.dart';

void main() {
  test('a draft can neither cross login boundaries nor return after A-B-A', () {
    var revision = 1;
    final drafts = ReplyDrafts<String>(session: () => revision);
    const key = (type: 1, oid: 50, parent: 4);
    final first = drafts.open(key)..save(['only A']);
    expect(first.current, isTrue);
    revision++;
    expect(first.current, isFalse);
    expect(first.content, isNull);
    final next = drafts.open(key);
    expect(next.content, isNull);
    next.save(['only B']);
    first.discard();
    expect(next.content, ['only B']);
    revision++;
    next.save(['late B']);
    expect(drafts.open(key).content, isNull);
    drafts.close();
  });

  test('drafts distinguish equal sums, type and disposed editors', () {
    final drafts = ReplyDrafts<String>();
    const first = (type: 1, oid: 50, parent: 4);
    const second = (type: 1, oid: 49, parent: 5);
    const third = (type: 14, oid: 50, parent: 4);
    final original = ['a'];
    final previous = drafts.open(first)..save(original);
    original.clear();
    drafts.open(second).save(['b']);
    drafts.open(third).save(['c']);
    final current = drafts.open(first);
    expect(current.content, ['a']);
    current.content!.clear();
    expect(current.content, ['a']);
    previous.save(['late']);
    expect(drafts.open(first).content, ['a']);
    expect(drafts.open(second).content, ['b']);
    final posted = drafts.open(third)
      ..discard()
      ..save(['after post']);
    expect(posted.content, isNull);
    expect(drafts.open(third).content, isNull);
    drafts.close();
    expect(() => drafts.open(first), throwsStateError);
  });

  test('time links recheck current media at tap time', () {
    final jumps = <Duration>[];
    var active = true;
    final controls = ReplyPlayback(
      active: () => active,
      durationMs: () => 12345,
      position: () => const Duration(seconds: 11),
      seek: jumps.add,
    );
    expect(controls.supportsImages, isFalse);
    expect(controls.accepts(-1), isFalse);
    expect(controls.jump(13), isFalse);
    expect(controls.jump(12), isTrue);
    expect(controls.timestamp, const Duration(seconds: 11));
    active = false;
    expect(controls.timestamp, isNull);
    expect(controls.jump(12), isFalse);
    expect(jumps, [const Duration(seconds: 12)]);
  });

  test('a screenshot completed after switching parts is disposed', () async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawColor(const ui.Color(0xFF112233), ui.BlendMode.src);
    final picture = recorder.endRecording();
    final image = picture.toImageSync(1, 1);
    picture.dispose();
    final delayed = Completer<ui.Image?>();
    var active = true;
    final controls = ReplyPlayback(
      active: () => active,
      durationMs: () => 5000,
      position: () => Duration.zero,
      seek: (_) {},
      capture: () => delayed.future,
    );
    final pending = controls.capture();
    active = false;
    delayed.complete(image);
    expect(await pending, isNull);
    expect(image.debugDisposed, isTrue);
    expect(await controls.capture(), isNull);
  });
}
