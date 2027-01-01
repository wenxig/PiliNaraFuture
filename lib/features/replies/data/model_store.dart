import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as path;

import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

/// Immutable files plus an atomic pointer per stage. A cancelled or failed
/// update can never turn a valid graph and its companion into a mixed pair.
final class ModelStore {
  ModelStore(Directory root) : this.lazy(() => root);
  ModelStore.lazy(this._directory);
  final Directory Function() _directory;
  late final Directory root = _directory();

  Directory _dir(ReviewStage stage) =>
      Directory(path.join(root.path, stage.name));
  File _active(ReviewStage stage) =>
      File(path.join(_dir(stage).path, 'active.json'));
  File get _legacy =>
      File(path.join(root.path, 'v1.0.0', legacyEncoder.asset.filename));
  File _file(ReviewStage stage, ModelBlob blob) =>
      stage == ReviewStage.image && blob.sha256 == legacyEncoder.sha256
      ? _legacy
      : File(path.join(_dir(stage).path, blob.sha256));

  InstalledModel locate(ModelPackage package) => (
    package: package,
    graph: _file(package.stage, package.graph).path,
    sidecar: package.sidecar == null
        ? null
        : _file(package.stage, package.sidecar!).path,
  );

  Future<bool> valid(ReviewStage stage, ModelBlob blob) =>
      verify(_file(stage, blob), blob);

  static Future<bool> verify(File file, ModelBlob blob) async {
    try {
      if (await file.length() != blob.size) return false;
      final digest = await Isolate.run(() => _hash(file.path));
      return digest == blob.sha256;
    } on PathNotFoundException {
      return false;
    }
  }

  static Future<String> _hash(String filename) async =>
      (await sha256.bind(File(filename).openRead()).first).toString();

  Future<InstalledModel?> restore(ReviewStage stage) async {
    final marker = _active(stage);
    final String data;
    try {
      if (await marker.length() > 8192) {
        throw const FormatException('Invalid model record');
      }
      data = await marker.readAsString();
    } on PathNotFoundException {
      return null;
    }
    final active = ModelPackage.fromRelease(jsonDecode(data))[stage];
    if (active == null) throw const FormatException('Incorrect model kind');
    for (final blob in active.files) {
      if (!await valid(stage, blob)) {
        throw const FormatException('Damaged model');
      }
    }
    return locate(active);
  }

  Future<void> write(
    ReviewStage stage,
    ModelBlob blob,
    Future<void> Function(File) transfer,
  ) async {
    final finalFile = _file(stage, blob);
    await finalFile.parent.create(recursive: true);
    final part = File('${finalFile.path}.part');
    try {
      await transfer(part);
      await part.rename(finalFile.path);
    } finally {
      await _delete(part);
    }
  }

  Future<void> activate(ModelPackage package) async {
    final marker = _active(package.stage);
    await marker.parent.create(recursive: true);
    final next = File('${marker.path}.part');
    try {
      await next.writeAsString(jsonEncode(package.toJson()), flush: true);
      await next.rename(marker.path);
    } finally {
      await _delete(next);
    }
  }

  Future<void> deactivate(ReviewStage stage) => _delete(_active(stage));

  /// Touch only files this store owns. Keep a previously downloaded encoder
  /// for the first upgrade even if no complete model has been activated yet.
  Future<void> prune(
    ReviewStage stage,
    InstalledModel? active, {
    bool remove = false,
  }) async {
    final keep = {active?.graph, active?.sidecar};
    final dir = _dir(stage);
    try {
      await for (final entry in dir.list(followLinks: false)) {
        final name = path.basename(entry.path);
        if (entry is File &&
            !keep.contains(entry.path) &&
            (name == 'active.json.part' || _owned.hasMatch(name))) {
          await _delete(entry);
        }
      }
    } on PathNotFoundException {
      // This stage may never have been installed.
    }
    if (stage == ReviewStage.image) {
      await _delete(File('${_legacy.path}.part'));
      if (remove || active != null && !keep.contains(_legacy.path)) {
        await _delete(_legacy);
      }
    }
  }

  static final _owned = RegExp(r'^[a-f0-9]{64}(?:\.part)?$');

  static Future<void> _delete(File file) async {
    try {
      await file.delete();
    } on PathNotFoundException {
      // The rename may already have consumed the temporary file.
    }
  }
}
