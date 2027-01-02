import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/storage/boxes.dart';

/// In-memory microbenchmark. Keep elapsed time informational and check only
/// the work done, so slower CI machines never have a wall-clock assertion.
void main() {
  test('read four preference paths 50,000 times per round', () async {
    final stores = LocalBoxes()
      ..setting = await Hive.openBox('setting', bytes: Uint8List(0))
      ..video = await Hive.openBox('video', bytes: Uint8List(0))
      ..localCache = await Hive.openBox('lc', bytes: Uint8List(0));
    addTearDown(Hive.close);
    final repo = Settings(stores);
    await repo.write(K.saveReply.to(true));
    await repo.write(K.articleFontSize.to(19));
    await repo.write(K.playSpeedDefault.to(1.25));
    await repo.write(K.historyPause.to(false));
    var total = 0.0;
    final runs = <int>[];
    for (var round = 0; round < 9; round++) {
      final watch = Stopwatch()..start();
      for (var i = 0; i < 50000; i++) {
        if (repo.read(K.saveReply)) total++;
        total += repo.read(K.articleFontSize);
        total += repo.read(K.playSpeedDefault);
        if (repo.read(K.historyPause)) total++;
      }
      runs.add(watch.elapsedMicroseconds);
    }
    expect(total, 21.25 * 50000 * 9);
    // ignore: avoid_print
    print('PREFS $runs');
  });
}
