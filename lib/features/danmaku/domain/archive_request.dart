/// A scheduler never sees HTTP paths, credentials or retry interceptors.
sealed class ArchiveRequest {
  const ArchiveRequest(this.cid);
  final int cid;
}

final class ArchiveManifest extends ArchiveRequest {
  const ArchiveManifest(super.cid);
}

final class ArchiveSnapshot extends ArchiveRequest {
  const ArchiveSnapshot(super.cid, this.day);
  final String day;
}

final class ArchivePack extends ArchiveRequest {
  const ArchivePack(super.cid, this.url);
  final String url;
}

class ArchiveFailure implements Exception {
  const ArchiveFailure(this.code, this.message, [this.retryAfter]);
  final int code;
  final String message;
  final Duration? retryAfter;
  bool get limited => const {-352, -412, -509, 412, 429}.contains(code);
  @override
  String toString() => message;
}
