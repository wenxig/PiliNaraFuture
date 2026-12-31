import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/download_folder.dart';
import 'package:pilinarafuture/models_new/download/download_info.dart';

/// One snapshot for the library, user folders and playback. Map insertion order
/// retains the most recently downloaded groups. Playback order is independent.
final class DownloadIndex {
  DownloadIndex(Iterable<BiliDownloadEntryInfo> entries) {
    final pages = <(String, String), DownloadPageInfo>{};
    for (final entry in entries) {
      final info = entry.seasonInfo;
      final id = entry.pageId;
      final key = DownloadSeasonInfo.keyFor(id, info);
      final group = _byKey.putIfAbsent(
        key,
        () => DownloadSeasonInfo(pageId: id, seasonInfo: info, pages: []),
      );
      _byCid.putIfAbsent(entry.cid, () => entry);
      _groupSize[key] = (_groupSize[key] ?? 0) + 1;
      final page = pages[(key, id)];
      if (page == null) {
        final next = DownloadPageInfo.fromEntry(entry, sortKey: info?.index);
        pages[(key, id)] = next;
        group.pages.add(next);
        _byPage.putIfAbsent(id, () => (group, next));
      } else {
        if (info == null && entry.sortKey < page.sortKey) {
          page
            ..cover = entry.cover
            ..sortKey = entry.sortKey;
        }
        page.entries.add(entry);
      }
    }
  }

  final _byKey = <String, DownloadSeasonInfo>{};
  final _byPage = <String, (DownloadSeasonInfo, DownloadPageInfo)>{};
  final _byCid = <int, BiliDownloadEntryInfo>{};
  final _groupSize = <String, int>{};

  List<DownloadSeasonInfo> get seasons => _byKey.values.toList();
  DownloadSeasonInfo? seasonByKey(String key) => _byKey[key];
  DownloadSeasonInfo? seasonOfPage(String id) => _byPage[id]?.$1;
  DownloadPageInfo? pageById(String id) => _byPage[id]?.$2;
  BiliDownloadEntryInfo? entryByCid(int? cid) => _byCid[cid];

  static List<BiliDownloadEntryInfo> entriesOfPage(DownloadPageInfo page) =>
      page.entries.toList()..sort(downloadEntrySort);

  static List<BiliDownloadEntryInfo> entriesOfSeason(
    DownloadSeasonInfo season,
  ) {
    final pages = season.pages.toList()
      ..sort((a, b) => a.sortKey.compareTo(b.sortKey));
    return [for (final page in pages) ...entriesOfPage(page)];
  }

  /// Legacy folders stored flat CIDs. Only a complete group may opt into
  /// tracking new members. Duplicate or missing CIDs cannot expand a subset.
  List<DownloadFolderItem> regroup(Iterable<int> cids) {
    final subset = DownloadIndex(cids.toSet().map(entryByCid).nonNulls);
    final items = <DownloadFolderItem>[];
    for (final group in subset._byKey.values) {
      final key = group.playlistKey;
      final size = subset._groupSize[key]!;
      if (size == _groupSize[key]) {
        if (group.seasonInfo != null) {
          items.add(DownloadFolderItem.season(key));
          continue;
        }
        if (size > 1) {
          items.add(DownloadFolderItem.page(group.pageId));
          continue;
        }
      }
      for (final page in group.pages) {
        items.addAll(DownloadFolderItem.ofEntries(page.entries));
      }
    }
    return items;
  }
}
