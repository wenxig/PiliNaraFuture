import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/http/pgc.dart';
import 'package:pilinarafuture/models/common/pgc_review_type.dart';
import 'package:pilinarafuture/models_new/pgc/pgc_review/data.dart';

enum ReviewAction { like, dislike, delete }

final class ShortReview {
  ShortReview({
    required this.mediaId,
    required this.stars,
    required this.content,
    this.reviewId,
    bool shareFeed = false,
  }) : shareFeed = reviewId == null && shareFeed {
    RangeError.checkValueInInterval(stars, 1, 5, 'stars');
  }

  final int mediaId;
  final int stars;
  final String content;
  final int? reviewId;
  final bool shareFeed;
  int get score => stars * 2;
}

abstract interface class ReviewSource {
  bool get current;
  Future<LoadingState<PgcReviewData>> read(
    int mediaId,
    PgcReviewType type,
    PgcReviewSortType sort,
    String? cursor,
  );
  Future<LoadingState<void>> change(
    int mediaId,
    int reviewId,
    ReviewAction action,
  );
  Future<LoadingState<void>> save(ShortReview review);
}

final class MediaReviews implements ReviewSource {
  final _owner = activeAccounts.main;
  @override
  bool get current => identical(activeAccounts.main, _owner);

  @override
  Future<LoadingState<PgcReviewData>> read(
    int mediaId,
    PgcReviewType type,
    PgcReviewSortType sort,
    String? cursor,
  ) => PgcHttp.pgcReview(
    mediaId: mediaId,
    type: type,
    sort: sort.sort,
    next: cursor,
  );

  @override
  Future<LoadingState<void>> change(
    int mediaId,
    int reviewId,
    ReviewAction action,
  ) => switch (action) {
    .like => PgcHttp.pgcReviewLike(mediaId: mediaId, reviewId: reviewId),
    .dislike => PgcHttp.pgcReviewDislike(mediaId: mediaId, reviewId: reviewId),
    .delete => PgcHttp.pgcReviewDel(mediaId: mediaId, reviewId: reviewId),
  };

  @override
  Future<LoadingState<void>> save(ShortReview review) {
    final id = review.reviewId;
    if (id != null) {
      return PgcHttp.pgcReviewMod(
        mediaId: review.mediaId,
        reviewId: id,
        score: review.score,
        content: review.content,
      );
    }
    return PgcHttp.pgcReviewPost(
      mediaId: review.mediaId,
      score: review.score,
      content: review.content,
      shareFeed: review.shareFeed,
    );
  }
}
