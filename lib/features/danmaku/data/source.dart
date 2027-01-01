import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;

import 'package:pilinarafuture/domain/media_files.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/danmaku/application/segments.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/grpc/dm.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/playback/source.dart';
import 'package:pilinarafuture/services/danmaku/session.dart';

Future<SegmentResult> fetchDanmakuSegment(int cid, int index) =>
    DmGrpc.dmSegMobile(cid: cid, segmentIndex: index + 1);

DanmakuSegments playbackSegments() => DanmakuSegments(
  fetch: fetchDanmakuSegment,
  onLookup: (access) => appPerformance.recordCache(.danmakuSegment, access),
  revision: () => activeAccounts.revision,
  collect: (cid, elems) => unawaited(_archive(cid, elems)),
);

Future<void> _archive(int cid, List<DanmakuElem> items) async {
  try {
    await archiveSession.current?.collectSegment(cid, items);
  } catch (error) {
    // An unavailable local archive must not interrupt online playback.
    if (kDebugMode) debugPrint('Archive write: ${error.runtimeType}');
  }
}

Future<void> collectCachedSegments(
  DanmakuSegments segments,
  int cid,
  DataSource? source,
) async {
  if (source is FileSource) {
    final entries = await readLocalDanmaku(source);
    await archiveSession.current?.collectSegment(cid, entries);
    return;
  }
  segments.collectCached(cid);
}

List<DanmakuElem> _decodeLocalDanmaku(Uint8List bytes) =>
    DmSegMobileReply.fromBuffer(bytes).elems;

Future<List<DanmakuElem>> readLocalDanmaku(FileSource source) async {
  final file = File(path.join(source.dir, MediaFiles.danmakuName));
  final Uint8List bytes;
  try {
    bytes = await file.readAsBytes();
  } on PathNotFoundException {
    return [];
  }
  if (bytes.length > 64 * 1024) return compute(_decodeLocalDanmaku, bytes);
  return _decodeLocalDanmaku(bytes);
}
