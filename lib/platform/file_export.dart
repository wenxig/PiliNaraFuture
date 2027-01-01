import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/storage/replace_file.dart';

typedef SaveBytes = Future<Uri?> Function(
  String name,
  Uint8List data,
  String mimeType,
);
typedef SaveLocation = Future<String?> Function(String name);

enum FileDelivery { saved, browser, canceled }

/// Byte pickers perform the write. Their result can be a content URI or a
/// browser blob, so it must never be treated as a second output file.
final fileExports = FileExports(
  browserDownload: kIsWeb,
  save: (name, data, mime) => FilePicker.saveFile(
    fileName: name,
    bytes: data,
    mimeType: mime,
  ),
  select: PlatformUtils.isDesktop
      ? (name) async => (await getSaveLocation(suggestedName: name))?.path
      : null,
);

final class FileExports {
  const FileExports({
    required this._save,
    this._select,
    this.browserDownload = false,
  });
  final bool browserDownload;

  final SaveBytes _save;
  final SaveLocation? _select;

  /// The default web picker triggers an anchor download and returns null.
  /// Only a confirmed native save may be used to clear the original data.
  Future<FileDelivery> deliver(
    String name,
    Uint8List data, {
    String mimeType = 'application/octet-stream',
  }) async {
    final result = await _save(name, data, mimeType);
    if (browserDownload) return FileDelivery.browser;
    return result == null ? FileDelivery.canceled : FileDelivery.saved;
  }

  Future<bool> bytes(
    String name,
    Uint8List data, {
    String mimeType = 'application/octet-stream',
  }) async =>
      await deliver(name, data, mimeType: mimeType) != FileDelivery.canceled;

  Future<bool> copy(String name, File source) => generate(
    name,
    write: (file) => source.copy(file.path),
    encode: source.readAsBytes,
  );

  /// Desktop exports stream into a staged file. A cancelled save never
  /// invokes the producer. On mobile and web, only the byte picker writes.
  Future<bool> generate(
    String name, {
    required Future<void> Function(File file) write,
    required Future<Uint8List> Function() encode,
    String mimeType = 'application/octet-stream',
  }) async {
    final select = _select;
    if (select == null) return bytes(name, await encode(), mimeType: mimeType);
    final path = await select(name);
    if (path == null) return false;
    await replaceFile(File(path), write, allowFileOnlyAccess: true);
    return true;
  }
}
