import 'dart:typed_data';

/// The picker can supply a disk file, an in-memory browser file, or a stream.
/// Keep access to its bytes outside both the form and the activity history.
typedef VideoInput = ({
  String name,
  Future<int?> Function() length,
  Stream<Uint8List> Function() open,
});

final class VideoSubmission {
  const VideoSubmission({
    required this.file,
    required this.title,
    required this.tid,
    required this.desc,
    required this.tag,
    required this.copyright,
    this.source = '',
  });

  final VideoInput file;
  final String title;
  final int tid;
  final String desc;
  final String tag;
  final int copyright;
  final String source;
}

enum UploadStatus { accepted, failed, cancelled, uncertain }

final class UploadResult {
  const UploadResult(this.status, {this.message, this.bvid, this.aid});

  final UploadStatus status;
  final String? message;
  final String? bvid;
  final Object? aid;
  bool get ok => status == UploadStatus.accepted;
}
