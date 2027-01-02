import 'package:path/path.dart' as path;

import 'package:pilinarafuture/domain/media_files.dart';
import 'package:pilinarafuture/playback/tracks.dart';

sealed class DataSource {
  final String videoSource;
  final String? audioSource;
  MediaTracks get tracks => (video: videoSource, audio: audioSource);

  DataSource({
    required this.videoSource,
    required this.audioSource,
  });
}

class NetworkSource extends DataSource {
  final List<MediaTracks> backups;

  NetworkSource({
    required super.videoSource,
    required super.audioSource,
    this.backups = const [],
  });
}

class FileSource extends DataSource {
  final String dir;
  final bool isMp4;

  FileSource({
    required this.dir,
    required this.isMp4,
    required bool hasDashAudio,
    required String typeTag,
  }) : super(
         videoSource: path.join(
           dir,
           typeTag,
           isMp4 ? MediaFiles.videoNameType1 : MediaFiles.videoNameType2,
         ),
         audioSource: isMp4 || !hasDashAudio
             ? null
             : path.join(dir, typeTag, MediaFiles.audioNameType2),
       );
}
