import 'package:pilinarafuture/features/video/presentation/navigation.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/download_playback.dart';

Future<void> openDownloadEntry({
  required BiliDownloadEntryInfo entry,
  DownloadVideoPlayContext? playContext,
}) async {
  final future = openVideo(
    aid: entry.avid,
    cid: entry.cid,
    cover: entry.cover,
    title: entry.showTitle,
    isVertical: entry.pageData?.isVertical ?? false,
    extraArguments: {
      'sourceType': SourceType.file,
      'entry': entry,
      'dirPath': entry.entryDirPath,
      ...?playContext?.toArguments(),
    },
  );
  if (future != null) {
    await future;
  }
}
