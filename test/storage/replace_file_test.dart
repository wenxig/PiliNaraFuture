import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/storage/replace_file.dart';

void main() {
  test(
    'failed or concurrent producers never expose partial metadata',
    () async {
      final temp = await Directory.systemTemp.createTemp('replace-file');
      addTearDown(() => temp.delete(recursive: true));
      final dest = File('${temp.path}/entry.json');
      await replaceText(dest, 'first');
      await expectLater(
        replaceFile<void>(dest, (pending) async {
          await pending.writeAsString('partial');
          expect(await dest.readAsString(), 'first');
          await replaceText(dest, 'second');
          throw const FormatException('invalid');
        }),
        throwsFormatException,
      );
      expect(await dest.readAsString(), 'second');
      await replaceBytes(dest, [0, 255, 0]);
      expect(await dest.readAsBytes(), [0, 255, 0]);
      expect(temp.listSync(), hasLength(1));
    },
  );
}
