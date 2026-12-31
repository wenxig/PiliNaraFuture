import 'dart:typed_data';

import 'package:hive_ce/hive.dart';
import 'package:pilinarafuture/grpc/bilibili/main/community/reply/v1.pb.dart'
    show ReplyInfo;
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:protobuf/protobuf.dart';

final savedReplies = ReplyArchive(() => localBoxes.reply);

/// The box is optional and can be reopened when settings are restored.
/// Backups retain their existing proto3 JSON format and decimal ID keys.
final class ReplyArchive {
  const ReplyArchive(this._box);
  final Box<Uint8List>? Function() _box;

  bool get enabled => _box() != null;

  Iterable<ReplyInfo> read() =>
      _box()?.values.map(ReplyInfo.fromBuffer) ?? const [];

  List<ReplyInfo> newestFirst() =>
      read().toList()..sort((a, b) => b.ctime.compareTo(a.ctime));

  Future<void> clear() async {
    await _box()?.clear();
  }

  Future<void> remove(String id) async {
    await _box()?.delete(id);
  }

  static Uint8List _encode(ReplyInfo value, {required bool withChildren}) {
    final copy = value.deepCopy()
      ..unknownFields.clear()
      ..clearTrackInfo();
    if (!withChildren) copy.replies.clear();
    return copy.writeToBuffer();
  }

  Future<void> save(ReplyInfo reply, {bool withChildren = true}) async {
    await _box()?.put(
      reply.id.toString(),
      _encode(reply, withChildren: withChildren),
    );
  }

  Future<void> seedCopies(ReplyInfo reply, {required int count}) async {
    final box = _box();
    if (box == null) return;
    final start = reply.oid.toInt();
    final data = _encode(reply, withChildren: false);
    await box.putAll({
      for (var i = 0; i < count; i++) (start + i).toString(): data,
    });
  }

  Future<void> restore(List<dynamic> list) async {
    final box = _box();
    if (box == null) return;
    final batch = <String, Uint8List>{};
    for (final json in list) {
      final reply = ReplyInfo.create()..mergeFromProto3Json(json);
      if (!reply.hasId() || reply.id <= 0) {
        throw const FormatException('Missing reply ID');
      }
      batch[reply.id.toString()] = reply.writeToBuffer();
    }
    await box.putAll(batch);
  }
}
