import 'package:pilinarafuture/utils/write_buffer.dart';

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pilinarafuture/settings/buffered_box.dart';

void main() {
  late Box<int> raw;
  late BufferedBox<int> box;
  setUp(() async {
    raw = await Hive.openBox<int>('write_queue', bytes: Uint8List(0));
    box = BufferedBox(
      raw,
      quiet: const Duration(milliseconds: 40),
      maxWait: const Duration(milliseconds: 90),
    );
  });
  tearDown(() async {
    if (box.isOpen) await box.close();
  });
  test('many callers share a batch and reads see the final value', () async {
    final events = <BoxEvent>[];
    final sub = box.watch().listen(events.add);
    final writes = [
      for (var i = 0; i < 500; i++) box.put('x', i),
      box.put('y', 3),
    ];
    expect(raw.isEmpty, true);
    expect(box.get('x'), 499);
    expect(box.toMap(), {'x': 499, 'y': 3});
    await box.flush();
    await Future.wait(writes);
    await Future<void>.delayed(Duration.zero);
    expect(raw.toMap(), box.toMap());
    expect(events.length, 2);
    await sub.cancel();
  });
  test('continuous writes cannot postpone persistence indefinitely', () async {
    final first = box.put('x', 1);
    final t = Timer.periodic(
      const Duration(milliseconds: 10),
      (t) => box.put('x', t.tick + 1),
    );
    try {
      await first.timeout(const Duration(seconds: 1));
      expect(raw.get('x'), greaterThan(1));
    } finally {
      t.cancel();
    }
  });
  test('pending delete and later write respect order', () async {
    await raw.put('a', 1);
    final a = box.put('b', 2);
    final b = box.delete('b');
    final c = box.delete('a');
    final d = box.put('a', 4);
    expect(box.toMap(), {'a': 4});
    await box.flush();
    await Future.wait([a, b, c, d]);
    expect(raw.toMap(), {'a': 4});
  });
  test('close drains queued changes and prevents later writes', () async {
    final pending = box.put('x', 9);
    await box.close();
    await pending;
    expect(() => box.put('x', 10), throwsStateError);
  });
  test('slow persistence does not overwrite newer updates', () async {
    final gate = Completer<void>();
    final saved = <Map<String, int>>[];
    final buffer = CoalescingWriter<String, int>((values) async {
      saved.add(values);
      await gate.future;
    }, maxKeys: 1);
    final first = buffer.put('a', 1);
    final second = buffer.put('a', 2);
    final last = buffer.put('a', 3);
    expect(buffer['a'], 3);
    expect(saved.length, 1);
    gate.complete();
    await Future.wait([first, second, last, buffer.flush()]);
    expect(saved, [
      {'a': 1},
      {'a': 3},
    ]);
  });
  test(
    'write failure reaches all waiters and does not poison next batch',
    () async {
      var fail = true;
      final buffer = CoalescingWriter<String, int>((values) async {
        if (fail) throw StateError('failed write');
      });
      final first = expectLater(buffer.put('a', 1), throwsStateError);
      final second = expectLater(buffer.put('b', 2), throwsStateError);
      await expectLater(buffer.flush(), throwsStateError);
      await Future.wait([first, second]);
      expect(buffer.isEmpty, true);
      fail = false;
      await Future.wait([buffer.put('b', 3), buffer.close()]);
    },
  );
}
