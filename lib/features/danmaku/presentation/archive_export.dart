import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:share_plus/share_plus.dart';

import 'package:pilinarafuture/features/danmaku/data/xml_export.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/platform/file_export.dart';
import 'package:pilinarafuture/services/danmaku/archive.dart';
import 'package:pilinarafuture/utils/share_utils.dart';

const _mime = 'application/xml';

Future<List<XmlReceipt>> exportArchives({
  required DanmakuArchive archive,
  required List<int> ids,
  required bool Function() active,
}) async {
  if (!active() || ids.isEmpty) return const [];
  if (kIsWeb) {
    final results = <XmlReceipt>[];
    for (final cid in ids) {
      if (!active()) break;
      try {
        final (count, bytes) = appPerformance.measureSync(
          Operation.archiveExport,
          () => archive.xmlBytes(cid),
        );
        final sent = await fileExports.bytes(
          XmlExports.name(cid),
          Uint8List.fromList(bytes),
          mimeType: _mime,
        );
        results.add((
          cid: cid,
          count: count,
          outcome: sent ? XmlDelivery.browser : XmlDelivery.canceled,
        ));
      } catch (_) {
        results.add((cid: cid, count: null, outcome: XmlDelivery.failed));
      }
    }
    return results;
  }
  final batch = XmlExports(
    active: active,
    write: (cid, path) => appPerformance.measure(
      Operation.archiveExport,
      () => archive.exportXml(cid, path),
    ),
  );
  if (PlatformUtils.isMobile || PlatformUtils.isMacOS) {
    return batch.share(ids, (files) async {
      final origin = await ShareUtils.sharePositionOrigin;
      if (!active()) return XmlDelivery.canceled;
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [for (final file in files) XFile(file.path, mimeType: _mime)],
          sharePositionOrigin: origin,
        ),
      );
      return switch (result.status) {
        ShareResultStatus.dismissed => XmlDelivery.canceled,
        ShareResultStatus.success => XmlDelivery.shared,
        _ => XmlDelivery.system,
      };
    });
  }
  final folder = await FilePicker.pickDirectory(
    dialogTitle: tr('archive.directory'),
  );
  if (folder == null || !active()) return const [];
  return batch.save(ids, Directory(folder.toFilePath()));
}

String describeXml(XmlReceipt receipt) {
  final status = switch (receipt.outcome) {
    XmlDelivery.saved => tr('archive.saved'),
    XmlDelivery.system => tr('archive.system'),
    XmlDelivery.shared => tr('archive.shared'),
    XmlDelivery.browser => tr('files.browser'),
    XmlDelivery.canceled => tr('archive.canceled'),
    XmlDelivery.exists => tr('archive.exists'),
    XmlDelivery.failed => tr('archive.failed'),
  };
  return [
    receipt.cid,
    if (receipt.count case final count?) tr('archive.count', [count]),
    status,
  ].join(' · ');
}
