import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/reviews/data/source.dart';
import 'package:pilinarafuture/models/common/pgc_review_type.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_review/data.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_review/list.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_review/stat.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';

class PgcReviewController
    extends ListPageModel<PgcReviewData, PgcReviewItemModel> {
  PgcReviewController({
    required this.type,
    required this.mediaId,
    ReviewSource? source,
  }) : source = source ?? MediaReviews();
  final ReviewSource source;

  final PgcReviewType type;
  final int mediaId;

  final count = Signal<int?>(null);
  String? next;
  final sortType = signal(PgcReviewSortType.def);

  @override
  void initialize() {
    super.initialize();
    queryData();
  }

  @override
  Future<void> onRefresh() {
    next = null;
    _deleted.clear();
    return super.onRefresh();
  }

  @override
  void checkIsEnd(int length) {
    final count = this.count.value;
    if (count != null && length >= count) {
      isEnd = true;
    }
  }

  @override
  List<PgcReviewItemModel>? getDataList(PgcReviewData response) {
    if (type == PgcReviewType.long &&
        sortType.value == PgcReviewSortType.latest) {
      count.value = null;
    } else {
      count.value = response.count;
    }
    final cursor = response.next;
    if (cursor != null && cursor == next) isEnd = true;
    next = cursor;
    if (_deleted.isEmpty) return response.list;
    return response.list?.where((e) => !_deleted.contains(e.reviewId)).toList();
  }

  final _pending = <int>{};
  final _deleted = <int>{};

  @override
  Future<LoadingState<PgcReviewData>> customGetData() async {
    if (!source.current) {
      return const Failure(null, kind: FailureKind.cancelled);
    }
    final res = await source.read(mediaId, type, sortType.peek(), next);
    return source.current
        ? res
        : const Failure(null, kind: FailureKind.cancelled);
  }

  /// A refresh can replace the original row while the request is in flight.
  /// Apply the intended state once, even if the new row includes our vote.
  Future<LoadingState<void>?> change(
    PgcReviewItemModel item,
    ReviewAction action,
  ) async {
    final id = item.reviewId;
    if (id == null ||
        disposed ||
        !source.current ||
        _deleted.contains(id) ||
        !_pending.add(id)) {
      return null;
    }
    final enable = switch (action) {
      .like => item.stat?.liked != 1,
      .dislike => item.stat?.disliked != 1,
      .delete => false,
    };
    try {
      final result = await source.change(mediaId, id, action);
      if (disposed || !source.current) return null;
      if (!result.isSuccess) return result;
      if (action == ReviewAction.delete) {
        _deleted.add(id);
        if (removeRows((row) => row.reviewId == id) > 0) {
          if (count.peek() case final value? when value > 0) {
            count.value = value - 1;
          }
        }
      } else {
        for (final row
            in loadingState.peek().dataOrNull ?? const <PgcReviewItemModel>[]) {
          if (row.reviewId != id) continue;
          final stat = row.stat ??= Stat();
          final liked = stat.liked == 1;
          final nextLike = action == ReviewAction.like
              ? enable
              : !enable && liked;
          final dislike = action == ReviewAction.dislike
              ? enable
              : !enable && stat.disliked == 1;
          final likes =
              (stat.likes ?? 0) + (nextLike ? 1 : 0) - (liked ? 1 : 0);
          stat
            ..likes = likes < 0 ? 0 : likes
            ..liked = nextLike ? 1 : 0
            ..disliked = dislike ? 1 : 0;
        }
        loadingState.notifyMutation();
      }
      return result;
    } finally {
      _pending.remove(id);
    }
  }

  void queryBySort() {
    sortType.value = sortType.peek() == PgcReviewSortType.def
        ? PgcReviewSortType.latest
        : PgcReviewSortType.def;
    replaceQuery();
  }
}
