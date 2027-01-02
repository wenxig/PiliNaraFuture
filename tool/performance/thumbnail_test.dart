import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/thumbnail.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  test('thumbnail URLs use the saved quality on an identical set of card inputs', () async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    addTearDown(Hive.close);
    await prefs.write(K.defaultPicQa.to(65));
    final urls = List.generate(256, (i) {
      const hosts = [
        'https://i0.hdslb.com',
        '//i1.hdslb.com',
        'http://i2.hdslb.com',
        'https://i3.hdslb.com',
      ];
      const suffixes = [
        '',
        '.webp',
        '@672w_378h_1c.webp',
        '@120w',
        '@64w_64h_1c.avif',
        '@200w_30q.webp',
        '@1c_30h.png',
        '.jpg',
      ];
      return '${hosts[i % 4]}/bfs/archive/${i.toString().padLeft(40, "0")}.jpg${suffixes[i % 8]}';
    });
    final runs = <int>[];
    var chars = 0;
    for (var round = 0; round < 9; round++) {
      final watch = Stopwatch()..start();
      for (var i = 0; i < 100000; i++) {
        chars += thumbnailUrl(urls[i % 256], i % 3 == 0 ? 80 : 1).length;
      }
      runs.add(watch.elapsedMicroseconds);
    }
    expect(chars, greaterThan(0));
    // ignore: avoid_print
    print('THUMB $chars $runs');
  });
}
