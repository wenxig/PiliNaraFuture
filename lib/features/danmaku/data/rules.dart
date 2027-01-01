import 'package:pilinarafuture/models/user/danmaku_rule.dart';
import 'package:pilinarafuture/settings/settings.dart';

final danmakuRules = DanmakuRules(prefs);

/// Synced filters may be replaced as a unit. Device-only senders belong to a
/// different namespace from numeric member IDs and never enter a server import.
final class DanmakuRules {
  DanmakuRules(this._settings);
  final Settings _settings;
  late final _local = _settings.snapshot(
    K.danmakuLocalSenders,
    (raw) => List<String>.unmodifiable(raw ?? const []),
  );
  late final _synced = _settings.snapshot(
    K.danmakuFilterRules,
    (raw) => raw ?? RuleFilter.empty(),
  );

  List<String> get local => _local();

  RuleFilter? _lastServer, _combined;
  List<String>? _lastLocal;
  RuleFilter get current {
    final server = _synced();
    final device = local;
    if (identical(_lastServer, server) && identical(_lastLocal, device)) {
      return _combined!;
    }
    _lastServer = server;
    _lastLocal = device;
    return _combined = RuleFilter(
      server.dmFilterString,
      server.dmRegExp,
      server.dmUid.followedBy(device),
    );
  }

  Future<void> blockLocal(String sender) async {
    final before = local;
    if (sender.isNotEmpty && !before.contains(sender)) {
      await _settings.write(K.danmakuLocalSenders.to([...before, sender]));
    }
  }

  Future<void> unblockLocal(String sender) async {
    final before = local;
    if (before.contains(sender)) {
      await _settings.write(
        K.danmakuLocalSenders.to([...before]..remove(sender)),
      );
    }
  }

  Future<void> replaceSynced(RuleFilter rules) async {
    if (!_synced().hasSameRules(rules)) {
      await _settings.write(K.danmakuFilterRules.to(rules));
    }
  }

  Future<void> addSynced(String sender) async {
    final previous = _synced();
    if (sender.isEmpty || previous.dmUid.contains(sender)) return;
    await replaceSynced(
      RuleFilter(previous.dmFilterString, previous.dmRegExp, [
        ...previous.dmUid,
        sender,
      ]),
    );
  }
}
