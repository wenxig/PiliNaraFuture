import 'package:pilinarafuture/models/common/search/article_search_type.dart';
import 'package:pilinarafuture/models/common/search/search_type.dart';
import 'package:pilinarafuture/models/common/search/user_search_type.dart';
import 'package:pilinarafuture/models/common/search/video_search_type.dart';

/// Local calendar boundaries keep the last day inclusive across DST changes.
final class PublicationRange {
  PublicationRange(DateTime start, DateTime end)
    : first = DateTime(start.year, start.month, start.day),
      last = DateTime(end.year, end.month, end.day) {
    if (last.isBefore(first)) throw ArgumentError('Publication date order');
  }
  final DateTime first;
  final DateTime last;
  int get from => first.millisecondsSinceEpoch ~/ 1000;
  int get through =>
      DateTime(last.year, last.month, last.day + 1).millisecondsSinceEpoch ~/
          1000 -
      1;

  static PublicationRange? preset(VideoPubTimeType value, DateTime now) {
    final days = switch (value) {
      VideoPubTimeType.all => 0,
      VideoPubTimeType.day => 1,
      VideoPubTimeType.week => 7,
      VideoPubTimeType.halfYear => 180,
    };
    return days == 0
        ? null
        : PublicationRange(
            DateTime(now.year, now.month, now.day - days + 1),
            now,
          );
  }
}

sealed class SearchOptions {
  const SearchOptions();
}

final class VideoOptions extends SearchOptions {
  const VideoOptions({
    this.order = ArchiveFilterType.totalrank,
    this.duration = VideoDurationType.all,
    this.zone = VideoZoneType.all,
    this.publication,
  });
  final ArchiveFilterType order;
  final VideoDurationType duration;
  final VideoZoneType zone;
  final PublicationRange? publication;

  bool get filtered =>
      order != .totalrank ||
      duration != .all ||
      zone != .all ||
      publication != null;
}

final class CreatorOptions extends SearchOptions {
  const CreatorOptions(this.order, this.role);
  final UserOrderType order;
  final UserType role;
}

final class ArticleOptions extends SearchOptions {
  const ArticleOptions(this.order, this.zone);
  final ArticleOrderType? order;
  final ArticleZoneType zone;
}

final class SearchQuery {
  const SearchQuery(this.type, this.keyword, this.page, {this.options});
  final SearchType type;
  final String keyword;
  final int page;
  final SearchOptions? options;

  bool get hasVideoFilter => switch (options) {
    VideoOptions(:final filtered) => filtered,
    _ => false,
  };

  /// "All" returns mixed cards only on its first unfiltered request. Further
  /// pages and server-side video filters both use the existing video search.
  SearchType get category =>
      type == .all && (page > 1 || hasVideoFilter) ? .video : type;
}
