import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/sharing/data/images.dart';
import 'package:pilinarafuture/features/sharing/domain/file_names.dart';
import 'package:pilinarafuture/observability/report.dart';
import 'package:pilinarafuture/storage/replace_file.dart';

void main() {
  late Directory root;
  late Directory target;
  late File first, second;
  late ImageExports exports;
  const one = 'https://cdn.invalid/a/photo.png?private=1';
  const two = 'https://cdn.invalid/b/photo.png';
  const broken = 'https://cdn.invalid/fail.png';

  setUp(() async {
    root = await Directory.systemTemp.createTemp('pili_images');
    target = await Directory('${root.path}/export').create();
    first = await File('${root.path}/cache1').writeAsString('first');
    second = await File('${root.path}/cache2').writeAsString('second');
    exports = ImageExports(
      (url) async => switch (url) {
        one => first,
        two => second,
        _ => throw StateError('failed'),
      },
    );
  });
  tearDown(() => root.delete(recursive: true));

  test(
    'decoded names cannot escape a directory or create Windows device names',
    () {
      expect(ExportNames.fromUrl(one), 'photo.png');
      expect(ExportNames.fromUrl('https://cdn.invalid/CON.webp'), '_CON.webp');
      expect(ExportNames.fromUrl('https://cdn.invalid/evil.exe'), 'evil.bin');
      expect(
        ExportNames.fromUrl('https://cdn.invalid/..%2fdir%5Cfile.jpg?secret'),
        '_dir_file.jpg',
      );
      expect(ExportNames.fromUrl('https://cdn.invalid/'), 'image');
      expect(ExportNames.fromUrl('https://cdn.invalid/%FF'), 'image');
      expect(
        ExportNames.fromUrl('https://cdn.invalid/a.jpg@!web-dynamic'),
        'a.jpg',
      );
      expect(
        ExportNames.fromUrl('https://cdn.invalid/a.jpg@456w_1c.webp'),
        'a.jpg@456w_1c.webp',
      );
      expect(
        ExportNames.fromUrl(
          'https://cdn.invalid/${'x' * 44}.exeExtraLongExtension',
        ),
        endsWith('.bin'),
      );
      final name = ExportNames.fromUrl('https://cdn.invalid/${'原图' * 200}.jpg');
      expect(utf8.encode(name).length, lessThan(220));
      expect(name, endsWith('.jpg'));
      final names = ExportNames();
      expect(names.next('photo.gif'), 'photo.gif');
      expect(names.next('photo (2).gif'), 'photo (2).gif');
      expect(names.next('PHOTO.GIF'), 'PHOTO (3).GIF');
    },
  );

  test('partial failure and duplicate names preserve the cache and all prior exports', () async {
    final original = await File('${target.path}/photo.png')
        .writeAsString('user');
    final receipt = await exports.directory([one, broken, two, one], target);
    expect(
      (receipt.delivered, receipt.requested, receipt.outcome),
      (3, 4, Outcome.incomplete),
    );
    expect(await original.readAsString(), 'user');
    for (final (n, expected) in [(2, 'first'), (3, 'second'), (4, 'first')]) {
      expect(
        await File('${target.path}/photo ($n).png').readAsString(),
        expected,
      );
    }
    expect(await first.readAsString(), 'first');
    expect(await second.readAsString(), 'second');
  });

  test('an export failure removes only its own reservation', () async {
    final dest = File('${target.path}/test');
    await expectLater(
      createNewFile<int>(dest, (staged) async {
        await staged.writeAsString('partial');
        throw StateError('disk');
      }),
      throwsStateError,
    );
    expect(target.listSync(), isEmpty);
    await dest.writeAsString('owned');
    expect(
      await createNewFile<int>(dest, (_) => throw StateError('existing')),
      isNull,
    );
    expect(await dest.readAsString(), 'owned');
  });

  test(
    'browser receives one lossless ZIP with every successful original',
    () async {
      var writes = 0;
      final result = await exports.browser([one, broken, two], (
        name,
        bytes,
        mime,
      ) async {
        writes++;
        expect((name, mime), ('images.zip', 'application/zip'));
        final zip = ZipDecoder().decodeBytes(bytes);
        expect(zip.map((file) => file.name), ['photo.png', 'photo (2).png']);
        expect(utf8.decode(zip.first.content), 'first');
        expect(utf8.decode(zip.last.content), 'second');
        return true;
      });
      expect((writes, result.delivered, result.complete), (1, 2, false));
    },
  );

  test('single browser image is unchanged and failed sources do not trigger downloads', () async {
    final result = await exports.browser([one], (name, bytes, mime) async {
      expect(
        (name, mime, utf8.decode(bytes)),
        ('photo.png', 'image/png', 'first'),
      );
      return true;
    });
    expect(result.complete, isTrue);
    final empty = await exports.browser([
      broken,
      broken,
    ], (_, _, _) => throw StateError('no output'));
    expect(empty.outcome, Outcome.failed);
  });

  test('gallery preserves selection order with bounded reads, including denied writes', () async {
    var active = 0, peak = 0;
    final started = {
      for (final n in [4, 8, 9]) n: Completer<void>(),
    };
    final pending = <Completer<File>>[];
    final loader = ImageExports((url) {
      active++;
      if (active > peak) peak = active;
      final request = Completer<File>();
      pending.add(request);
      started[pending.length]?.complete();
      return request.future.whenComplete(() {
        active--;
      });
    });
    final response = loader.gallery(
      List.generate(9, (i) => 'https://cdn.invalid/$i.jpg'),
      (images) async {
        expect(images.map((i) => i.name), List.generate(9, (i) => '$i.jpg'));
        return 0;
      },
    );
    for (final MapEntry(key: size, value: ready) in started.entries) {
      await ready.future;
      expect(pending.length, size);
      for (final request in pending.reversed) {
        if (!request.isCompleted) request.complete(first);
      }
    }
    final result = await response;
    expect((peak, active, result.outcome), (4, 0, Outcome.failed));
    expect(first.existsSync(), isTrue);
  });
}
