import 'dart:async';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/member.dart';
import 'package:pilinarafuture/http/msg.dart';
import 'package:pilinarafuture/models_new/msg/im_user_infos/datum.dart';

final pendantLookup = PendantLookup(
  batchSize: () => activeAccounts.main.isLogin ? 30 : 1,
  fetch: (ids) async {
    if (ids.length == 1) {
      final result = await MemberHttp.memberCardInfo(mid: ids.first);
      final card = result.dataOrNull?.card;
      return card == null ? {} : {ids.first: card.pendant?.image};
    }
    final result = await MsgHttp.imUserInfos(uids: ids.join(','));
    return {
      for (final user in result.dataOrNull ?? const <ImUserInfosData>[])
        if (user.mid != null) user.mid!: user.pendant?.image,
    };
  },
);

class PendantLookup {
  PendantLookup({required this.fetch, required this.batchSize});

  final Future<Map<int, String?>> Function(List<int>) fetch;
  final int Function() batchSize;
  final _pending = <int, Completer<String?>>{};
  final _listeners = <int, List<bool Function()>>{};
  final _cache = <int, (DateTime, Future<String?>)>{};
  bool _running = false;

  Future<String?> resolve(int mid, {bool Function()? active}) {
    final cached = _cache[mid];
    if (cached != null && cached.$1.isAfter(DateTime.now())) return cached.$2;
    (_listeners[mid] ??= []).add(active ?? () => true);
    final request = _pending.putIfAbsent(mid, Completer<String?>.new);
    if (!_running) {
      _running = true;
      unawaited(_drain());
    }
    return request.future;
  }

  Future<void> _drain() async {
    while (_pending.isNotEmpty) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
      // Skip rows scrolled off screen while waiting for an earlier batch.
      final ids = <int>[];
      final limit = batchSize();
      for (final id in _pending.keys.toList()) {
        if (!_listeners[id]!.any((active) => active())) {
          _listeners.remove(id);
          _pending.remove(id)!.complete(null);
          continue;
        }
        ids.add(id);
        if (ids.length == limit) break;
      }
      if (ids.isEmpty) continue;
      Map<int, String?> images = {};
      try {
        images = await fetch(ids);
      } catch (_) {
        // An unavailable profile must never block the base avatar.
      }
      for (final id in ids) {
        _listeners.remove(id);
        final request = _pending.remove(id)!;
        final ttl = images.containsKey(id)
            ? const Duration(minutes: 5)
            : const Duration(seconds: 30);
        _cache.remove(id);
        _cache[id] = (DateTime.now().add(ttl), request.future);
        if (_cache.length > 512) _cache.remove(_cache.keys.first);
        request.complete(images[id]);
      }
    }
    _running = false;
  }
}
