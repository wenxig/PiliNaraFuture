import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:path/path.dart' as path;

import 'package:pilinarafuture/features/sharing/domain/file_names.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/storage/replace_file.dart';
import 'package:pilinarafuture/utils/extension/iterable_ext.dart';

typedef NamedImage = ({File file, String name});
typedef DeliverImages = Future<bool> Function(
  String name,
  Uint8List bytes,
  String mime,
);

final class ImageReceipt {
  const ImageReceipt(this.requested, this.delivered);
  final int requested;
  final int delivered;
  bool get complete => requested > 0 && delivered == requested;
  Outcome get outcome => complete
      ? Outcome.success
      : delivered == 0
      ? Outcome.failed
      : Outcome.incomplete;
}

/// Cache files are borrowed. A failed operation may clean up only its own
/// staged export. Limit reads to four and consume them in selection order.
final class ImageExports {
  const ImageExports(this._load);
  final Future<File> Function(String url) _load;

  Future<NamedImage?> _read(String url) async {
    try {
      final file = await _load(url);
      if (await file.length() == 0) return null;
      return (file: file, name: ExportNames.fromUrl(url));
    } catch (_) {
      return null;
    }
  }

  Stream<NamedImage> _sources(List<String> urls) async* {
    for (final batch in urls.mapChunked(4, _read)) {
      final images = await Future.wait(batch);
      for (final image in images) {
        if (image != null) yield image;
      }
    }
  }

  Future<ImageReceipt> directory(List<String> urls, Directory directory) async {
    var written = 0;
    final names = ExportNames();
    await for (final source in _sources(urls)) {
      try {
        while (true) {
          final name = names.next(source.name);
          final added = await createNewFile(
            File(path.join(directory.path, name)),
            (file) => source.file.copy(file.path),
          );
          if (added == null) continue;
          written++;
          break;
        }
      } on FileSystemException {
        // A cache eviction or inaccessible target affects only this entry.
      }
    }
    return ImageReceipt(urls.length, written);
  }

  Future<ImageReceipt> gallery(
    List<String> urls,
    Future<int> Function(List<NamedImage>) save,
  ) async {
    final names = ExportNames();
    final ready = <NamedImage>[];
    await for (final source in _sources(urls)) {
      ready.add((file: source.file, name: names.next(source.name)));
    }
    if (ready.isEmpty) return ImageReceipt(urls.length, 0);
    return ImageReceipt(
      urls.length,
      (await save(ready)).clamp(0, ready.length),
    );
  }

  /// Use a single browser download for a selection. Already-compressed
  /// originals are stored verbatim and fed to the encoder one at a time.
  Future<ImageReceipt> browser(List<String> urls, DeliverImages deliver) async {
    if (urls.isEmpty) return const ImageReceipt(0, 0);
    if (urls.length == 1) {
      final source = await _read(urls.single);
      if (source == null) return const ImageReceipt(1, 0);
      final sent = await deliver(
        source.name,
        await source.file.readAsBytes(),
        mime(source.name),
      );
      return ImageReceipt(1, sent ? 1 : 0);
    }
    final stream = OutputMemoryStream();
    try {
      final zip = ZipEncoder()..startEncode(stream);
      final names = ExportNames();
      var count = 0;
      await for (final source in _sources(urls)) {
        final Uint8List bytes;
        try {
          bytes = await source.file.readAsBytes();
        } on FileSystemException {
          continue;
        }
        zip.add(
          ArchiveFile.noCompress(names.next(source.name), bytes.length, bytes),
        );
        count++;
        await Future<void>.delayed(Duration.zero);
      }
      zip.endEncode();
      final sent =
          count > 0 &&
          await deliver('images.zip', stream.getBytes(), 'application/zip');
      return ImageReceipt(urls.length, sent ? count : 0);
    } finally {
      stream.closeSync();
    }
  }

  static String mime(String name) =>
      switch (path.extension(name).toLowerCase()) {
        '.png' => 'image/png',
        '.jpg' || '.jpeg' => 'image/jpeg',
        '.gif' => 'image/gif',
        '.avif' => 'image/avif',
        '.webp' => 'image/webp',
        '.heic' => 'image/heic',
        '.mp4' => 'video/mp4',
        '.mov' => 'video/quicktime',
        _ => 'application/octet-stream',
      };
}
