import 'package:pilinarafuture/http/dynamics.dart';
import 'package:pilinarafuture/models/common/dynamic/dynamics_type.dart';
import 'package:pilinarafuture/models/dynamics/up.dart';
import 'package:pilinarafuture/storage/boxes.dart';

class DynamicUpReadService {
  static const _maxStoredUps = 5000;
  Future<void> _checks = Future.value();

  String _key(int account) => 'dynamicUpRead:$account';

  Future<void> markRead(int account, int mid) {
    if (account <= 0 || mid <= 0) return Future.value();
    final key = _key(account);
    final state = Map<String, int>.from(
      localBoxes.localCache.get(key, defaultValue: const <String, int>{})
          as Map<Object?, Object?>,
    );
    final creator = '$mid';
    state
      ..remove(creator)
      ..[creator] = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    while (state.length > _maxStoredUps) {
      state.remove(state.keys.first);
    }
    return localBoxes.localCache.put(key, state);
  }

  Future<void> filterRead(
    int account,
    List<UpItem> items, {
    required bool Function() isCurrent,
    required void Function() onChange,
  }) {
    if (account <= 0) return Future.value();
    final key = _key(account);
    final state = localBoxes.localCache.get(key);
    if (state is! Map) return Future.value();

    final candidates = <(UpItem, int)>[];
    for (final item in items) {
      if (state['${item.mid}'] case final int readAt
          when item.hasUpdate == true) {
        item.hasUpdate = false;
        candidates.add((item, readAt));
      }
    }
    if (candidates.isEmpty) return Future.value();

    return _checks = _checks.then((_) async {
      if (!isCurrent()) return;
      var next = 0;
      Future<void> check() async {
        while (isCurrent() && next < candidates.length) {
          final (item, readAt) = candidates[next++];
          try {
            final response = await DynamicsHttp.followDynamic(
              type: DynamicsTabType.up,
              hostMid: item.mid,
            );
            if (!isCurrent()) return;
            if (localBoxes.localCache.get(key)?['${item.mid}'] != readAt) {
              continue;
            }
            final posts = response.dataOrNull?.items;
            if (posts?.any((post) {
                  final author = post.modules.moduleAuthor;
                  return author?.mid == item.mid &&
                      (author?.pubTs ?? 0) > readAt;
                }) ==
                true) {
              item.hasUpdate = true;
              onChange();
            }
          } on Exception {
            // Keep the last local read status when the request fails.
          }
        }
      }

      await Future.wait([check(), check(), check()]);
    });
  }
}
