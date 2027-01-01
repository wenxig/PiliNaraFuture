import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/favorites/application/assignment.dart';
import 'package:pilinarafuture/http/fav.dart';
import 'package:pilinarafuture/models_new/fav/fav_folder/list.dart';

final class ResourceFolders implements AssignmentSource {
  ResourceFolders(this.rid, this.type);
  final Object rid;
  final int type;
  final _owner = activeAccounts.main;
  final _revision = activeAccounts.mainRevision.value;

  @override
  bool get current =>
      _revision == activeAccounts.mainRevision.value &&
      identical(activeAccounts.main, _owner);

  @override
  Future<LoadingState<List<FavFolderInfo>>> folders() async {
    final result = await FavHttp.videoInFolder(
      mid: _owner.mid,
      rid: rid,
      type: type,
    );
    return result.mapSuccess((data) => data.list ?? const []);
  }

  @override
  Future<LoadingState<void>> update({
    required List<int> add,
    required List<int> remove,
  }) => FavHttp.favVideo(
    resources: '$rid:$type',
    addIds: add.join(','),
    delIds: remove.join(','),
  );

  @override
  Future<LoadingState<void>> removeAll() =>
      FavHttp.unfavAll(rid: rid, type: type);
}
