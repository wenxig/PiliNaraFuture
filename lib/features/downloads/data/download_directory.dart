import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:path/path.dart' as path;
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/storage/replace_file.dart';

final class DownloadSnapshot {
  const DownloadSnapshot({
    this.completed = const [],
    this.waiting = const [],
    this.invalid = 0,
  });

  final List<BiliDownloadEntryInfo> completed;
  final List<BiliDownloadEntryInfo> waiting;
  final int invalid;
}

/// Filesystem traversal, parsing and migrations never mutate a visible list.
/// The common empty-directory case avoids creating a worker at startup.
abstract final class DownloadDirectory {
  static const metadata = 'entry.json';
  static const _ugcSeasonKeyPrefix = 'ugc-season:';

  static Future<DownloadSnapshot> scan(String root) async {
    if (kIsWeb) return const DownloadSnapshot();
    final directory = await Directory(root).create(recursive: true);
    if (await directory.list().where((e) => e is Directory).isEmpty) {
      return const DownloadSnapshot();
    }
    return Isolate.run(() => _scan(root));
  }

  static Future<DownloadSnapshot> _scan(String root) async {
    final completed = <BiliDownloadEntryInfo>[];
    final waiting = <BiliDownloadEntryInfo>[];
    var invalid = 0;

    for (final page in Directory(root).listSync()) {
      if (page is! Directory) continue;
      for (final part in page.listSync()) {
        if (part is! Directory) continue;
        final file = File(path.join(part.path, metadata));
        if (!file.existsSync()) continue;
        try {
          final json =
              jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
          final migrated = _migrateAutoFolder(json);
          final entry = BiliDownloadEntryInfo.fromJson(json, part.path)
            ..pageDirPath = page.path
            ..entryDirPath = part.path;
          if (entry.pageData == null &&
              (entry.source == null || entry.ep == null)) {
            throw const FormatException('Missing part');
          }
          if (migrated) await replaceText(file, jsonEncode(json));
          (entry.isCompleted ? completed : waiting).add(entry);
        } on FormatException {
          invalid++;
        } on TypeError {
          invalid++;
        } on ArgumentError {
          invalid++;
        } on StateError {
          invalid++;
        }
      }
    }
    completed.sort((a, b) => b.timeUpdateStamp.compareTo(a.timeUpdateStamp));
    return DownloadSnapshot(
      completed: completed,
      waiting: waiting,
      invalid: invalid,
    );
  }

  /// 一次性迁移：早期版本把 UGC 合集归属写成 `auto_folder_*`，这里换算成条目
  /// 自带的 `season_info`，换算后按 season_info 分组，并删掉旧字段。已有
  /// `season_info` 的条目直接跳过，因此重复执行无副作用。
  ///
  /// 换算不出封面与 UP 主时用条目自身的值兜底；PGC 与分P 的归属由 `pageId` /
  /// `sortKey` 两个 getter 提供，不经过这里。
  static bool _migrateAutoFolder(Map<String, dynamic> json) {
    if (json['season_info'] != null) {
      return false;
    }
    final sourceKey = json['auto_folder_source_key'];
    final title = json['auto_folder_title'];
    if (sourceKey is! String ||
        !sourceKey.startsWith(_ugcSeasonKeyPrefix) ||
        title is! String ||
        title.isEmpty) {
      return false;
    }
    final seasonId = int.tryParse(
      sourceKey.substring(_ugcSeasonKeyPrefix.length),
    );
    if (seasonId == null) {
      return false;
    }
    json['season_info'] = SeasonInfo(
      index: json['auto_folder_index'] as int? ?? 0,
      id: seasonId,
      title: title,
      cover: json['cover'] as String? ?? '',
      mid: json['owner_id'] as int? ?? 0,
      uname: json['owner_name'] as String? ?? '',
    ).toJson();
    json
      ..remove('auto_folder_title')
      ..remove('auto_folder_source_key')
      ..remove('auto_folder_index');
    return true;
  }
}
