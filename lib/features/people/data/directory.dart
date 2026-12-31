import 'package:pilinarafuture/domain/user_visibility.dart';
import 'package:pilinarafuture/settings/settings.dart';

final people = PeopleDirectory(prefs);

/// Local visibility rules and aliases share a store but keep their separate
/// scopes. A decode or filtering pass can retain an immutable snapshot.
final class PeopleDirectory {
  PeopleDirectory(this._settings);

  final Settings _settings;
  late final _blocked = _settings.snapshot(K.blackMids, _ids);
  late final _dynamics = _settings.snapshot(K.dynamicsBlockedMids, _ids);
  late final _allowed = _settings.snapshot(K.whitelistMids, _names);
  late final _recommendations = _settings.snapshot(
    K.recommendBlockedMids,
    _names,
  );
  late final _replies = _settings.snapshot(K.replyBlockedMids, _names);
  late final _remarks = _settings.snapshot(K.remarkMids, _names);

  static Set<int> _ids(Set<int>? ids) =>
      ids == null ? const <int>{} : Set.unmodifiable(ids);
  static Map<int, String> _names(Map<int, String>? names) =>
      names == null ? const {} : Map.unmodifiable(names);

  Set<int> get blocked => _blocked();
  Set<int> get hiddenDynamics => _dynamics();
  Map<int, String> get allowed => _allowed();
  Map<int, String> get hiddenRecommendations => _recommendations();
  Map<int, String> get hiddenReplies => _replies();
  Map<int, String> get remarks => _remarks();

  bool allows(int? mid) => mid != null && allowed.containsKey(mid);
  UserVisibility get visibility =>
      UserVisibility(blocked: blocked, allowed: allowed.containsKey);

  Future<void> block(int mid) => mergeBlocked([mid]);
  Future<void> unblock(int mid) async {
    if (blocked.contains(mid)) {
      await _settings.write(K.blackMids.to({...blocked}..remove(mid)));
    }
  }

  /// Validate the complete legacy backup before the first write.
  Future<void> restoreBlocked(List<Object?> items) async {
    if (items.any((id) => id is! int)) {
      throw const FormatException('UID');
    }
    await _settings.write(K.blackMids.to(items.cast<int>().toSet()));
  }

  Future<void> mergeBlocked(Iterable<int> ids) async {
    final current = blocked;
    final next = {...current, ...ids};
    if (next.length != current.length) {
      await _settings.write(K.blackMids.to(next));
    }
  }

  Future<void> replaceAllowed(Map<int, String> names) =>
      _settings.write(K.whitelistMids.to(names));
  Future<void> allow({required int mid, required String name}) =>
      replaceAllowed({
        ...allowed,
        mid: name.trim().isEmpty ? 'UID:$mid' : name.trim(),
      });
  Future<void> replaceDynamics(Set<int> ids) =>
      _settings.write(K.dynamicsBlockedMids.to(ids));
  Future<void> hideDynamics(int mid) =>
      replaceDynamics({...hiddenDynamics, mid});
  Future<void> replaceRecommendations(Map<int, String> names) =>
      _settings.write(K.recommendBlockedMids.to(names));
  Future<void> hideRecommendations(int mid, String name) =>
      replaceRecommendations({...hiddenRecommendations, mid: name});
  Future<void> replaceReplies(Map<int, String> names) =>
      _settings.write(K.replyBlockedMids.to(names));
  Future<void> hideReplies(int mid, String name) =>
      replaceReplies({...hiddenReplies, mid: name});

  Future<void> setRemark(int mid, String text) {
    final updated = {...remarks};
    final trimmed = text.trim();
    if (trimmed.isEmpty) {
      updated.remove(mid);
    } else {
      updated[mid] = trimmed;
    }
    return _settings.write(K.remarkMids.to(updated));
  }
}
