import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/platform/file_export.dart';

void main() {
  final data = Uint8List.fromList([0, 1, 2, 255]);
  for (final uri in [
    'blob:https://example.org/export',
    'content://external/downloads/42',
    'file:///virtual/saved.png',
    null,
  ]) {
    test('a byte picker writes the real bytes once, result $uri', () async {
      final calls = <String>[];
      final files = FileExports(
        save: (name, bytes, mimeType) async {
          calls.add('$name:$mimeType');
          expect(bytes, same(data));
          return uri == null ? null : Uri.parse(uri);
        },
      );
      expect(
        await files.bytes('a.png', data, mimeType: 'image/png'),
        uri != null,
      );
      expect(calls, ['a.png:image/png']);
    });
  }

  test('browser dispatch is distinct from native cancellation and confirmed storage', () async {
    final files = FileExports(
      browserDownload: true,
      save: (_, _, _) async => null,
    );
    expect(await files.deliver('report.txt', data), FileDelivery.browser);
    expect(await files.bytes('a.zip', data), true);
    final cancelled = FileExports(save: (_, _, _) async => null);
    expect(await cancelled.deliver('report.txt', data), FileDelivery.canceled);
    final failed = FileExports(
      browserDownload: true,
      save: (_, _, _) => throw StateError('failed'),
    );
    await expectLater(failed.deliver('report.txt', data), throwsStateError);
  });

  test('a picker failure is not reported as a successful save', () async {
    final files = FileExports(save: (_, _, _) => throw StateError('failed'));
    await expectLater(files.bytes('a.png', data), throwsStateError);
  });

  test('byte-only platforms encode once and never touch files', () async {
    var encodes = 0;
    final files = FileExports(
      save: (name, bytes, mime) async {
        expect((name, mime), ('a.zip', 'application/zip'));
        expect(bytes, data);
        return Uri.parse('content://export');
      },
    );
    expect(
      await files.generate(
        'a.zip',
        mimeType: 'application/zip',
        write: (_) => throw StateError('no file access'),
        encode: () async {
          encodes++;
          return data;
        },
      ),
      isTrue,
    );
    expect(encodes, 1);
  });

  test(
    'desktop cancellation never opens either the source or a target',
    () async {
      final files = FileExports(
        select: (_) async => null,
        save: (_, _, _) => throw StateError('no byte picker'),
      );
      expect(await files.copy('a.webp', File('nonexistent')), isFalse);
    },
  );

  test('failed production leaves a previous backup intact, retry replaces it and no scratch files remain', () async {
    final temp = await Directory.systemTemp.createTemp('export-test');
    addTearDown(() => temp.delete(recursive: true));
    final dest = File('${temp.path}/a.zip');
    await dest.writeAsString('previous');
    final files = FileExports(
      select: (name) async => '${temp.path}/$name',
      save: (_, _, _) => throw StateError('no byte picker'),
    );
    await expectLater(
      files.generate(
        'a.zip',
        write: (file) async {
          await file.writeAsBytes(data);
          expect(await dest.readAsString(), 'previous');
          throw const FormatException('broken export');
        },
        encode: () => throw StateError('no buffering'),
      ),
      throwsFormatException,
    );
    expect(await dest.readAsString(), 'previous');
    expect(temp.listSync(), hasLength(1));
    expect(
      await files.generate(
        'a.zip',
        write: (file) => file.writeAsBytes(data),
        encode: () => throw StateError('no buffering'),
      ),
      isTrue,
    );
    expect(await dest.readAsBytes(), data);
    expect(temp.listSync(), hasLength(1));
    expect(await files.copy('a.zip', dest), isTrue);
    expect(await dest.readAsBytes(), data);
  });
}
