import 'package:pilinarafuture/utils/id_utils.dart';

final class Contact {
  const Contact({required this.mid, required this.name, required this.avatar});
  final int mid;
  final String name;
  final String avatar;
}

abstract interface class ShareSource {
  bool get current;
  Future<List<Contact>> recent();
  Future<bool> card(int mid);
  Future<bool> note(int mid, String message);
}

enum ShareResult { empty, busy, sent, partial, failed }

/// Scoped to one share card and its author. A successful card and its optional
/// text are separate acknowledgements. Retrying should only send missing parts.
final class ShareDraft {
  ShareDraft(this.source);
  final ShareSource source;
  final _contacts = <Contact>[];
  final _selected = <int>{};
  final _cardsAwaitingText = <int>{};
  bool _sending = false;
  List<Contact> get contacts => List.unmodifiable(_contacts);
  bool get sending => _sending;
  bool selected(int mid) => _selected.contains(mid);

  Future<void> load() async {
    final incoming = await source.recent();
    if (!source.current) return;
    final seen = {for (final person in _contacts) person.mid};
    _contacts.addAll(incoming.where((c) => seen.add(c.mid)));
  }

  void choose(Contact contact) {
    if (_sending) return;
    _contacts
      ..removeWhere((c) => c.mid == contact.mid)
      ..insert(0, contact);
    _selected.add(contact.mid);
  }

  void toggle(int mid) {
    if (_sending) return;
    if (!_selected.remove(mid)) _selected.add(mid);
  }

  Future<ShareResult> send(String text) async {
    if (_sending) return .busy;
    if (_selected.isEmpty) return .empty;
    if (!source.current) return .failed;
    _sending = true;
    final targets = _selected.toList(growable: false);
    try {
      final results = await Future.wait(
        targets.map((mid) => _deliver(mid, text)),
      );
      for (var i = 0; i < results.length; i++) {
        if (results[i]) _selected.remove(targets[i]);
      }
      if (results.every((sent) => sent)) return .sent;
      return results.any((sent) => sent) ||
              targets.any(_cardsAwaitingText.contains)
          ? .partial
          : .failed;
    } finally {
      _sending = false;
    }
  }

  Future<bool> _deliver(int mid, String text) async {
    try {
      if (!source.current) return false;
      if (!_cardsAwaitingText.contains(mid)) {
        if (!await source.card(mid)) return false;
        _cardsAwaitingText.add(mid);
      }
      if (text.isNotEmpty &&
          (!source.current || !await source.note(mid, text))) {
        return false;
      }
      _cardsAwaitingText.remove(mid);
      return true;
    } catch (_) {
      // A failure in one conversation must not discard other acknowledgements.
      return false;
    }
  }
}

/// Older share cards include only a numeric AV number, sometimes as text.
/// Prefer a valid BV value as that is the identifier used to resolve the CID.
({int aid, String bvid})? sharedVideo({Object? bvid, Object? aid}) {
  if (bvid is String) {
    final id = IdUtils.tryBv2av(bvid);
    if (id != null && id > 0) return (aid: id, bvid: bvid);
  }
  final id = switch (aid) {
    int value => value,
    String value => int.tryParse(value),
    _ => null,
  };
  if (id == null || id <= 0 || id >= IdUtils.MAX_AID) return null;
  return (aid: id, bvid: IdUtils.av2bv(id));
}
