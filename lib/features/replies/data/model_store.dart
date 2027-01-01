import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as path;

import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';

typedef SavedDownload = ({
  ModelPackage package,
  int received,
  Set<ModelAsset> complete,
});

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
  File _pending(ReviewStage stage) =>
      File(path.join(_dir(stage).path, 'pending.json'));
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

  static Future<int> bytesOnDisk(File file, int limit) async {
    try {
      final length = await file.length();
      return length > limit ? 0 : length;
    } on PathNotFoundException {
      return 0;
    }
  }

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

  Future<ModelPackage?> _read(ReviewStage stage, File marker) async {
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
    return active;
  }

  /// A pending record is never an active model. Its byte counts are hints
  /// for the UI, not a substitute for rechecking the file before inference.
  Future<SavedDownload?> pending(ReviewStage stage) async {
    final ModelPackage? package;
    try {
      package = await _read(stage, _pending(stage));
    } on FormatException {
      return null;
    }
    if (package == null) return null;
    var received = 0;
    final complete = <ModelAsset>{};
    for (final blob in package.files) {
      final file = _file(stage, blob);
      final size = await bytesOnDisk(file, blob.size);
      final saved = size == blob.size
          ? size
          : await bytesOnDisk(File('${file.path}.part'), blob.size);
      received += saved;
      if (saved == blob.size) complete.add(blob.asset);
    }
    return (
      package: package,
      received: received,
      complete: Set<ModelAsset>.unmodifiable(complete),
    );
  }

  Future<InstalledModel?> restore(ReviewStage stage) async {
    final active = await _read(stage, _active(stage));
    if (active == null) return null;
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
    Future<void> Function(File) transfer, {
    bool keepPartial = false,
  }) async {
    final finalFile = _file(stage, blob);
    await finalFile.parent.create(recursive: true);
    final part = File('${finalFile.path}.part');
    try {
      await transfer(part);
      await part.rename(finalFile.path);
    } finally {
      if (!keepPartial) await _delete(part);
    }
  }

  Future<void> begin(ModelPackage package) =>
      _writeMarker(package, _pending(package.stage));

  Future<void> activate(ModelPackage package) =>
      _writeMarker(package, _active(package.stage));

  Future<void> _writeMarker(ModelPackage package, File marker) async {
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
    ModelPackage? pending,
  }) async {
    final keep = {active?.graph, active?.sidecar};
    if (pending != null) {
      keep.add(_pending(stage).path);
      for (final blob in pending.files) {
        final target = _file(stage, blob).path;
        keep.addAll([target, '$target.part']);
      }
    }
    final dir = _dir(stage);
    try {
      await for (final entry in dir.list(followLinks: false)) {
        final name = path.basename(entry.path);
        if (entry is File &&
            !keep.contains(entry.path) &&
            (name == 'active.json.part' ||
                name == 'pending.json' ||
                name == 'pending.json.part' ||
                _owned.hasMatch(name))) {
          await _delete(entry);
        }
      }
    } on PathNotFoundException {
      // This stage may never have been installed.
    }
    if (stage == ReviewStage.image) {
      final part = File('${_legacy.path}.part');
      if (!keep.contains(part.path)) await _delete(part);
      if ((remove || active != null) && !keep.contains(_legacy.path)) {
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
