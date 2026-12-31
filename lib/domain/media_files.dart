/// Stable names of files on disk. Keep existing offline libraries readable.
abstract final class MediaFiles {
  static const videoNameType1 = '0.mp4';
  static const _fileExt = '.m4s';
  static const audioNameType2 = 'audio$_fileExt';
  static const videoNameType2 = 'video$_fileExt';
  static const coverName = 'cover.jpg';
  static const danmakuName = 'danmaku.pb';
  static const playbackMetaName = 'playback_meta.json';
  static const downloadDir = 'download';
  static const subtitleIndexName = 'index.json';
  static String subtitleVttName(String lan) => '$lan.vtt';
  static const subtitleDir = 'subtitles';
  static const subtitleExt = '.subtitle';
}
