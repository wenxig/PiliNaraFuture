import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/danmaku/data/xml_export.dart';

void main() {
  late XmlExports batch;
  bool active = true;
  final written = <int>[];
  setUp(() {
    active = true;
    written.clear();
    batch = XmlExports(
      write: (cid, path) async {
        written.add(cid);
        await File(path).writeAsString('<id>$cid</id>');
        if (cid == 9) throw const FormatException('bad xml');
        if (cid == 75) active = false;
        return cid * 5;
      },
      active: () => active,
    );
  });
  test('one share sheet for multiple files, preserve order and remove temporary files', () async {
    var shares = 0;
    late Directory temp;
    final result = await batch.share([2, 9, 5], (files) async {
      shares++;
      temp = files.first.parent;
      expect(await Future.wait(files.map((file) => file.readAsString())), [
        '<id>2</id>',
        '<id>5</id>',
      ]);
      return XmlDelivery.shared;
    });
    expect(shares, 1);
    expect(result.map((r) => r.outcome), [
      XmlDelivery.shared,
      XmlDelivery.failed,
      XmlDelivery.shared,
    ]);
    expect(result.map((r) => r.count), [10, null, 25]);
    expect(temp.existsSync(), false);
  });
  test(
    'directory exports skip existing files and clean up failed new writes',
    () async {
      final dir = await Directory.systemTemp.createTemp('dm-test-');
      addTearDown(() => dir.delete(recursive: true));
      final before = File('${dir.path}/danmaku-1.xml');
      await before.writeAsString('mine');
      final receipts = await batch.save([1, 9, 3], dir);
      expect(written, [9, 3]);
      expect(receipts.map((r) => r.outcome), [
        XmlDelivery.exists,
        XmlDelivery.failed,
        XmlDelivery.saved,
      ]);
      expect(await before.readAsString(), 'mine');
      expect(
        await File('${dir.path}/danmaku-3.xml').readAsString(),
        '<id>3</id>',
      );
      expect(await dir.list().toList(), hasLength(2));
    },
  );
  test('close suppresses remaining work and a late platform picker', () async {
    final receipts = await batch.share([2, 75, 3], (_) => fail('closed'));
    expect(written, [2, 75]);
    expect(receipts.map((r) => r.outcome), everyElement(XmlDelivery.canceled));
  });
  test('canceling and throwing both close the staging directory', () async {
    for (final fails in [false, true]) {
      late Directory directory;
      final receipts = await batch.share([3], (files) async {
        directory = files.first.parent;
        if (fails) throw StateError('share failed');
        return XmlDelivery.canceled;
      });
      expect(directory.existsSync(), false);
      expect(
        receipts.single.outcome,
        fails ? XmlDelivery.failed : XmlDelivery.canceled,
      );
    }
  });
}
