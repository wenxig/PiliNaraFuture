import 'package:dio/dio.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/favorites/domain/folder.dart';
import 'package:pilinarafuture/http/observe_load.dart';
import 'package:pilinarafuture/http/transport/request_slot.dart';
import 'package:pilinarafuture/models_new/space/space_fav/data.dart';
import 'package:pilinarafuture/models_new/space/space_fav/list.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef ProfileFolderPage = ({List<SpaceFavItemModel> rows, bool hasMore});
typedef ReadProfileFolders = Future<LoadingState<ProfileFolderPage>> Function(
  FolderSource source,
  int mid,
  int page,
  CancelToken token,
);
typedef _FolderId = ({int id, int? type});

/// Each section has an independent cursor. A deleted folder may occur again
/// in an overlapping response, but may be restored by a subsequent refresh.
final class ProfileFolders {
  ProfileFolders(this.source, this.mid, this._read);
  final FolderSource source;
  final int mid;
  final ReadProfileFolders _read;
  final _requests = RequestSlot();
  final _seen = <_FolderId>{};
  final expanded = signal(true);
  final _rows = signal<List<SpaceFavItemModel>>([]);
  final _count = signal<int?>(null);
  final _more = signal(false);
  final _busy = signal(false);
  final _failed = signal(false);
  var _page = 2;
  String? title;

  List<SpaceFavItemModel> get rows => _rows.value;
  int get count => _count.value ?? rows.length;
  bool get hasMore => _more.value;
  bool get busy => _busy.value;
  bool get failed => _failed.value;

  void reset(SpaceFavData data) {
    invalidate();
    _page = 2;
    title = data.name;
    final initial = data.mediaListResponse;
    _seen.clear();
    _rows.value = _unique(initial?.list ?? const []).toList();
    _count.value = initial?.count;
    _more.value = (initial?.count ?? 0) > (initial?.list?.length ?? 0);
    _failed.value = false;
  }

  Iterable<SpaceFavItemModel> _unique(List<SpaceFavItemModel> items) sync* {
    for (final item in items) {
      final id = item.id ?? item.mediaId;
      if (id == null || _seen.add((id: id, type: item.type))) yield item;
    }
  }

  void remove(SpaceFavItemModel item) {
    final items = _rows.peek();
    final index = items.indexWhere((row) => identical(row, item));
    if (index < 0) return;
    if (_count.peek() case final count? when count > 0) {
      _count.value = count - 1;
    }
    _rows.value = items.toList()..removeAt(index);
  }

  Future<void> next() {
    if (!_more.peek()) return Future.value();
    return _requests.run((attempt) async {
      _busy.value = true;
      _failed.value = false;
      try {
        final result = await observeLoad(Operation.pagination, () async {
          final page = await _read(source, mid, _page, attempt.token);
          return attempt.current
              ? page
              : const Failure(null, kind: FailureKind.cancelled);
        });
        if (!attempt.current) return;
        if (result case Success<ProfileFolderPage>(:final response)) {
          final additions = _unique(response.rows).toList();
          if (additions.isNotEmpty) {
            _rows.value = [..._rows.peek(), ...additions];
          }
          _page++;
          _more.value = response.hasMore && response.rows.isNotEmpty;
        } else if (result is Failure && result.kind != FailureKind.cancelled) {
          _failed.value = true;
        }
      } catch (_) {
        if (attempt.current) _failed.value = true;
      } finally {
        if (attempt.current) _busy.value = false;
      }
    });
  }

  void invalidate() {
    _requests.invalidate();
    _busy.value = false;
  }

  void close() => _requests.close();
}
