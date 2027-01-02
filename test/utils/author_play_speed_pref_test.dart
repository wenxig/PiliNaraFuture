import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/models/common/video/author_play_speed.dart';
import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/speeds.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox(
      'test_setting_author_speed',
      bytes: Uint8List(0),
    );
    localBoxes.video = await Hive.openBox(
      'test_video_author_speed',
      bytes: Uint8List(0),
    );
    addTearDown(Hive.close);
  });

  setUp(() async {
    await localBoxes.video.clear();
    await localBoxes.setting.clear();
  });

  Future<void> put(AuthorPlaySpeed entry) async {
    expect(
      await prefs.editAuthor(
        entry.mid,
        expected: prefs.authorPlaySpeeds[entry.mid],
        next: entry,
      ),
      SpeedChange.saved,
    );
  }

  group('Author play speed storage', () {
    test('upsert adds and updates the entry for one author', () async {
      await put(
        const AuthorPlaySpeed(mid: 42, name: 'UP主', speed: 2.0),
      );
      expect(prefs.authorPlaySpeeds[42]?.speed, 2.0);
      expect(prefs.authorPlaySpeeds[42]?.name, 'UP主');

      await put(
        const AuthorPlaySpeed(mid: 42, name: 'UP主', speed: 1.5),
      );
      expect(prefs.authorPlaySpeeds[42]?.speed, 1.5);
      expect(prefs.authorPlaySpeeds.length, 1);
    });

    test('upsert keeps other authors intact', () async {
      await prefs.write(
        K.authorPlaySpeeds.to({
          42: const AuthorPlaySpeed(mid: 42, name: 'A', speed: 1.5),
        }),
      );

      await put(
        const AuthorPlaySpeed(mid: 43, name: 'B', speed: 3.0),
      );

      expect(prefs.authorPlaySpeeds.length, 2);
      expect(prefs.authorPlaySpeeds[42]?.speed, 1.5);
      expect(prefs.authorPlaySpeeds[43]?.speed, 3.0);
    });

    test('remove deletes only the target author and is idempotent', () async {
      await prefs.write(
        K.authorPlaySpeeds.to({
          42: const AuthorPlaySpeed(mid: 42, name: 'A', speed: 1.5),
          43: const AuthorPlaySpeed(mid: 43, name: 'B', speed: 3.0),
        }),
      );

      expect(
        await prefs.editAuthor(
          42,
          expected: prefs.authorPlaySpeeds[42],
          next: null,
        ),
        SpeedChange.saved,
      );
      expect(prefs.authorPlaySpeeds.containsKey(42), isFalse);
      expect(prefs.authorPlaySpeeds[43]?.speed, 3.0);

      expect(
        await prefs.editAuthor(
          42,
          expected: prefs.authorPlaySpeeds[42],
          next: null,
        ),
        SpeedChange.saved,
      );
      expect(prefs.authorPlaySpeeds.length, 1);
    });

    test('playSpeedForAuthor falls back to global default', () async {
      await prefs.write(
        K.authorPlaySpeeds.to({
          42: const AuthorPlaySpeed(mid: 42, name: 'A', speed: 1.5),
        }),
      );

      expect(prefs.playSpeedForAuthor(42), 1.5);
      expect(prefs.playSpeedForAuthor(999), prefs.defaultSpeed);
      expect(prefs.playSpeedForAuthor(null), prefs.defaultSpeed);
    });

    test('out of order editors merge other creators but never overwrite a stale selection', () async {
      const first = AuthorPlaySpeed(mid: 42, name: 'A', speed: 2);
      const next = AuthorPlaySpeed(mid: 42, name: 'A', speed: 1.75);
      const other = AuthorPlaySpeed(mid: 43, name: 'B', speed: 3);
      await put(first);
      final left = prefs.editAuthor(43, expected: null, next: other);
      final right = prefs.editAuthor(42, expected: first, next: next);
      expect(await Future.wait([left, right]), everyElement(SpeedChange.saved));
      expect(
        await prefs.editAuthor(42, expected: first, next: null),
        SpeedChange.stale,
      );
      expect(
        await prefs.editAuthor(42, expected: null, next: first),
        SpeedChange.stale,
      );
      expect(
        await prefs.editAuthor(42, expected: next, next: other),
        SpeedChange.invalid,
      );
      expect(prefs.authorPlaySpeeds, {42: next, 43: other});
      expect(() => prefs.authorPlaySpeeds.clear(), throwsUnsupportedError);
    });

    test('preset changes revalidate the menu and protect defaults', () async {
      for (final speed in [double.nan, double.infinity, -1.0, 0.0]) {
        expect(await prefs.editSpeed(.add, speed), SpeedChange.invalid);
      }
      expect(await prefs.editSpeed(.add, 1.3), SpeedChange.saved);
      expect(await prefs.editSpeed(.add, 1.3), SpeedChange.duplicate);
      expect(
        prefs.speedList,
        orderedEquals([...K.speedsList.initial, 1.3]..sort()),
      );
      expect(await prefs.editSpeed(.defaultSpeed, 2), SpeedChange.saved);
      expect(await prefs.editSpeed(.hold, 1.5), SpeedChange.saved);
      for (final speed in [1.0, 2.0, 1.5]) {
        expect(await prefs.editSpeed(.remove, speed), SpeedChange.protected);
      }
      expect(await prefs.editSpeed(.remove, 1.3), SpeedChange.saved);
      expect(await prefs.editSpeed(.defaultSpeed, 1.3), SpeedChange.stale);
      await prefs.write(K.enableAutoLongPressSpeed.to(true));
      expect(await prefs.editSpeed(.hold, 2), SpeedChange.stale);
      expect(prefs.holdSpeed, 1.5);
      expect(prefs.defaultSpeed, 2);
    });

    test(
      'reset only restores presets and preserves saved creator overrides',
      () async {
        const entry = AuthorPlaySpeed(mid: 42, name: 'A', speed: 1.3);
        await prefs.editSpeed(.add, 1.3);
        await prefs.editSpeed(.defaultSpeed, 1.5);
        await put(entry);
        await prefs.reset(K.speedsList);
        expect(prefs.speedList, isNot(contains(1.3)));
        expect(prefs.playSpeedForAuthor(42), 1.3);
        expect(prefs.playSpeedForAuthor(null), 1.5);
        expect(
          await prefs.editAuthor(42, expected: entry, next: entry),
          SpeedChange.stale,
        );
      },
    );
  });
}
