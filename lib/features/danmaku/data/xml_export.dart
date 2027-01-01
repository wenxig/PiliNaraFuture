import 'dart:io';

import 'package:path/path.dart' as p;

import 'package:pilinarafuture/storage/replace_file.dart';

enum XmlDelivery { saved, shared, system, browser, canceled, exists, failed }

typedef XmlReceipt = ({int cid, int? count, XmlDelivery outcome});
typedef XmlWriter = Future<int> Function(int cid, String path);
typedef XmlShare = Future<XmlDelivery> Function(List<File> files);

/// Prepare each XML stream independently. A failed file should not suppress
/// the others, and an existing destination always belongs to the user.
final class XmlExports {
  const XmlExports({required this.write, required this.active});

  final XmlWriter write;
  final bool Function() active;
  static String name(int cid) => 'danmaku-$cid.xml';

  Future<List<XmlReceipt>> save(Iterable<int> ids, Directory directory) async {
    final results = <XmlReceipt>[];
    for (final cid in ids) {
      if (!active()) break;
      final file = File(p.join(directory.path, name(cid)));
      try {
        await file.create(exclusive: true);
      } on FileSystemException catch (error) {
        final exists = error is PathExistsException;
        results.add((
          cid: cid,
          count: null,
          outcome: exists ? XmlDelivery.exists : XmlDelivery.failed,
        ));
        continue;
      }
      try {
        final count = await replaceFile(
          file,
          (stage) => write(cid, stage.path),
        );
        results.add((cid: cid, count: count, outcome: XmlDelivery.saved));
      } catch (_) {
        try {
          if (await file.length() == 0) await file.delete();
        } on FileSystemException {
          // The destination may have been removed during the write.
        }
        results.add((cid: cid, count: null, outcome: XmlDelivery.failed));
      }
    }
    return results;
  }

  Future<List<XmlReceipt>> share(Iterable<int> ids, XmlShare send) async {
    final temp = await Directory.systemTemp.createTemp('danmaku-');
    final prepared = <int, int?>{};
    final files = <File>[];
    try {
      for (final cid in ids) {
        if (!active()) break;
        final file = File(p.join(temp.path, name(cid)));
        try {
          prepared[cid] = await write(cid, file.path);
          files.add(file);
        } catch (_) {
          prepared[cid] = null;
        }
      }
      var status = XmlDelivery.canceled;
      if (files.isNotEmpty && active()) {
        try {
          status = await send(files);
        } catch (_) {
          status = XmlDelivery.failed;
        }
      }
      return [
        for (final entry in prepared.entries)
          (
            cid: entry.key,
            count: entry.value,
            outcome: entry.value == null ? XmlDelivery.failed : status,
          ),
      ];
    } finally {
      await temp.delete(recursive: true);
    }
  }
}
