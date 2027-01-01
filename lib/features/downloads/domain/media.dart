import 'package:pilinarafuture/domain/media_files.dart';
import 'package:pilinarafuture/models/video/play/url.dart' show Volume;
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/bili_download_media_file_info.dart';
import 'package:pilinarafuture/models_new/sponsor_block/segment_item.dart';

typedef OfflineTrack = ({String file, String url});

/// Resolving a URL cannot change a queue entry. The current attempt applies
/// the result only after it has verified ownership.
final class OfflineMedia {
  const OfflineMedia({
    required this.info,
    required this.quality,
    required this.description,
    this.clips,
    this.volume,
  });

  final BiliDownloadMediaInfo info;
  final int quality;
  final String description;
  final List<SegmentItemModel>? clips;
  final Volume? volume;

  OfflineTrack get video => switch (info) {
    None() => throw StateError('No video selected'),
    Type1(:final segmentList) => (
      file: MediaFiles.videoNameType1,
      url: segmentList.first.url,
    ),
    Type2(:final video) => (
      file: MediaFiles.videoNameType2,
      url: video.first.baseUrl,
    ),
  };

  OfflineTrack? get audio {
    if (info case Type2(:final audio)) {
      final track = audio?.firstOrNull;
      if (track != null) {
        return (file: MediaFiles.audioNameType2, url: track.baseUrl);
      }
    }
    return null;
  }

  void applyTo(BiliDownloadEntryInfo entry) {
    if (info is None || video.url.isEmpty) {
      throw StateError('No video selected');
    }
    entry
      ..mediaType = info is Type2 ? 2 : 1
      ..hasDashAudio = audio != null
      ..typeTag = quality.toString()
      ..videoQuality = quality
      ..preferedVideoQuality = quality
      ..qualityPithyDescription = description
      ..volume = volume;
    if (entry.ep != null) entry.segments = clips;
    if (info case Type2(:final video)) {
      final first = video.first;
      entry.pageData
        ?..width = first.width
        ..height = first.height;
      entry.ep
        ?..width = first.width
        ..height = first.height;
    }
  }
}
