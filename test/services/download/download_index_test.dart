import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/services/download/download_index.dart';

BiliDownloadEntryInfo entry(
  int aid,
  int cid,
  int part, {
  int? season,
  int order = 0,
}) =>
    BiliDownloadEntryInfo(
        avid: aid,
        bvid: 'BV$aid',
        title: 'video $aid',
        cover: 'cover $cid',
        isCompleted: true,
        totalBytes: 40,
        downloadedBytes: 40,
        guessedTotalBytes: 40,
        preferedVideoQuality: 80,
        totalTimeMilli: 15000,
        danmakuCount: 2,
        pageData: PageInfo(cid: cid, page: part, hasAlias: false, tid: 0),
        seasonInfo: season == null
            ? null
            : SeasonInfo(
                index: order,
                id: season,
                title: 'series',
                cover: '',
                mid: 1,
                uname: '',
              ),
      )
      ..pageDirPath = 'page-$aid'
      ..entryDirPath = 'entry-$cid';

void main() {
  test('recent groups retain source order while playback uses season and part indices', () {
    final entries = [
      entry(101, 4, 2, season: 7, order: 2),
      entry(102, 3, 3),
      entry(103, 1, 1, season: 7, order: 1),
      entry(101, 2, 1, season: 7, order: 2),
      entry(102, 5, 1),
    ];
    final index = DownloadIndex(entries);
    expect(index.seasons.map((s) => s.playlistKey), [
      'ugc-season:7',
      'pgc:102',
    ]);
    final season = index.seasonByKey('ugc-season:7')!;
    expect(index.seasonOfPage('103'), same(season));
    expect(index.pageById('101')!.sortKey, 2);
    expect(index.pageById('102')!.cover, 'cover 5');
    expect(index.entryByCid(1), same(entries[2]));
    expect(DownloadIndex.entriesOfSeason(season).map((e) => e.cid), [1, 2, 4]);
    expect(
      DownloadIndex.entriesOfPage(index.pageById('102')!).map((e) => e.cid),
      [5, 3],
    );
    expect(season.pages.first.entries.map((e) => e.cid), [4, 2]);
  });

  test('legacy folders expand only complete groups even with duplicate or obsolete IDs', () {
    final index = DownloadIndex([
      entry(10, 1, 1, season: 77),
      entry(11, 2, 1, season: 77),
      entry(12, 3, 1),
      entry(12, 4, 2),
      entry(13, 5, 1),
    ]);
    expect(index.regroup([1, 1, 88, 3, 5]).map((i) => i.key), [
      'entry:1',
      'entry:3',
      'entry:5',
    ]);
    expect(index.regroup([4, 3, 2, 1, 5]).map((i) => i.key), [
      'page:12',
      'season:ugc-season:77',
      'entry:5',
    ]);
    expect(index.regroup([99]), isEmpty);
  });

  test('storage round trip keeps sort order, IDs, preferred quality and existing status keys', () {
    final original = entry(3, 8, 2, season: 4, order: 3)
      ..preferedAudioQuality = 30280;
    final json = original.toJson();
    final restored = BiliDownloadEntryInfo.fromJson(json, 'entry-8');
    expect(restored.toJson(), json);
    expect(restored.cid, 8);
    expect(restored.sortKey, 2);
    expect(restored.seasonInfo!.index, 3);
    expect(restored.preferedAudioQuality, 30280);
    expect(DownloadStatus.getPlayUrl.isDownloading, isTrue);
    expect(DownloadStatus.completed.isDownloading, isFalse);
    expect(
      DownloadStatus.failDownload.localeKey,
      'download.status.failDownload',
    );
  });
}
