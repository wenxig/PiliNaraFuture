import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/presentation/collection.dart';

class _Collection extends FavoriteCollection<List<int>, int, int> {
  final request = Completer<LoadingState<void>>();
  int dispatched = 0;
  List<int> rows = [1, 2, 3];
  @override
  int identityOf(int item) => item;
  @override
  Future<LoadingState<List<int>>> customGetData() async => Success(rows);
  @override
  Future<LoadingState<void>> unfavorite(int id) {
    dispatched++;
    return request.future;
  }
}

void main() {
  test(
    'removal follows logical identity through refresh, ignoring duplicate taps',
    () async {
      final group = _Collection()..start();
      addTearDown(group.dispose);
      await group.queryData();
      final pending = group.remove(2);
      expect(await group.remove(2), isNull);
      group.rows = [3, 1, 2];
      await group.onRefresh();
      group.request.complete(const Success(null));
      expect((await pending)?.isSuccess, isTrue);
      expect(group.loadingState.value.data, [3, 1]);
      expect(group.dispatched, 1);
    },
  );
  test(
    'a failed removal or a delayed response cannot change a different view',
    () async {
      final group = _Collection()..start();
      await group.queryData();
      final pending = group.remove(2);
      group.dispose();
      group.request.complete(const Success(null));
      expect(await pending, isNull);
      expect(group.loadingState.value.data, [1, 2, 3]);
      final other = _Collection()..start();
      addTearDown(other.dispose);
      await other.queryData();
      other.request.complete(const Failure('rejected'));
      expect(await other.remove(3), isA<Failure>());
      expect(other.loadingState.value.data, [1, 2, 3]);
    },
  );
}
