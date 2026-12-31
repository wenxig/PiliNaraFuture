import 'package:pilinarafuture/services/download/download_folder_service.dart';
import 'package:pilinarafuture/services/download/download_library_service.dart';
import 'package:pilinarafuture/services/download/download_service.dart';

/// App-owned offline resources. Pages can come and go without restarting
/// the directory scan, attaching duplicate subscriptions or clearing a queue.
final class DownloadSession {
  DownloadSession(this.queue) {
    folders = DownloadFolderService(queue);
    library = DownloadLibraryService(queue, folders);
  }

  final DownloadService queue;
  late final DownloadFolderService folders;
  late final DownloadLibraryService library;
  Future<void> get ready => library.waitForInitialization;
  Future<void>? _closing;

  Future<void> stop() => _closing ??= _close();

  Future<void> _close() async {
    library.dispose();
    folders.dispose();
    try {
      await queue.stop();
    } finally {
      await ready;
    }
  }
}
