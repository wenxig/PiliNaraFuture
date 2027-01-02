import 'dart:math';

import 'package:pilinarafuture/models/common/list_order.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';

/// Playback order is independent of the server indexes used by sharing,
/// resuming and part numbers. Refreshing always replaces the item objects.
final class EpisodeSeries<T extends BaseEpisodeItem> {
  const EpisodeSeries._(
    this.id,
    this.title,
    this._source,
    this.items,
    this.order,
  );

  final int? id;
  final String? title;
  final List<T> _source;
  final List<T> items;
  final ListOrder order;

  factory EpisodeSeries._read(
    List<T>? source, {
    int? id,
    String? title,
    EpisodeSeries<T>? previous,
  }) {
    final items = List<T>.unmodifiable(source ?? const []);
    final order = previous?.order ?? ListOrder.asc;
    final ordered = switch (order) {
      .asc => items,
      .desc => List<T>.unmodifiable(items.reversed),
      .shuffle => _refreshedOrder(previous!.items, items),
    };
    return EpisodeSeries._(id, title, items, ordered, order);
  }

  EpisodeSeries<T> _rotate(Random? random) {
    final next = order.next;
    final ordered = switch (next) {
      .asc => _source,
      .desc => List<T>.unmodifiable(_source.reversed),
      .shuffle => List<T>.unmodifiable(List.of(_source)..shuffle(random)),
    };
    return EpisodeSeries._(id, title, _source, ordered, next);
  }

  static Object? _key(BaseEpisodeItem item) {
    if (item.id case final id?) return (id: id);
    if (item.cid case final cid?) return (cid: cid);
    return item.bvid;
  }

  // Consume each occurrence at most once, even for duplicate IDs. Newly
  // published entries follow the retained shuffle in server order.
  static List<E> _refreshedOrder<E extends BaseEpisodeItem>(
    List<E> old,
    List<E> fresh,
  ) {
    final positions = <Object, List<int>>{};
    for (var i = fresh.length - 1; i >= 0; i--) {
      if (_key(fresh[i]) case final key?) (positions[key] ??= []).add(i);
    }
    final used = List.filled(fresh.length, false);
    final items = <E>[];
    for (final item in old) {
      final indexes = positions[_key(item)];
      if (indexes == null || indexes.isEmpty) continue;
      final index = indexes.removeLast();
      items.add(fresh[index]);
      used[index] = true;
    }
    for (var i = 0; i < fresh.length; i++) {
      if (!used[i]) items.add(fresh[i]);
    }
    return List.unmodifiable(items);
  }
}

/// One snapshot drives side panels, full-screen panels and playback.
final class EpisodeDirectory {
  EpisodeDirectory._(this._video, this.parts, this.sections, this.cid);

  /// Keep API order for stable offline queue metadata even while playback
  /// is shuffled or reversed. An empty season is an ordinary multi-part video.
  static List<BaseEpisodeItem> downloads(VideoDetailData video) =>
      List.unmodifiable([
        if (video.hasSeason)
          for (final section in video.ugcSeason!.sections!) ...?section.episodes
        else
          ...?video.pages,
      ]);

  factory EpisodeDirectory.read(
    VideoDetailData video,
    int cid, {
    EpisodeDirectory? previous,
  }) {
    final old = previous?._video;
    final sameVideo =
        old != null &&
        (video.bvid != null
            ? video.bvid == old.bvid
            : video.aid != null && video.aid == old.aid);
    final season = video.ugcSeason;
    final seasonId = season?.id ?? video.seasonId;
    final sameSeason =
        old != null &&
        seasonId != null &&
        seasonId == (old.ugcSeason?.id ?? old.seasonId);
    final before = <int, EpisodeSeries<EpisodeItem>>{
      if (sameSeason)
        for (final section in previous!.sections) ?section.id: section,
    };
    final sections = season?.sections;
    return EpisodeDirectory._(
      video,
      EpisodeSeries._read(
        video.pages,
        previous: sameVideo ? previous!.parts : null,
      ),
      List.unmodifiable([
        if (sections != null)
          for (final section in sections)
            EpisodeSeries<EpisodeItem>._read(
              section.episodes,
              id: section.id,
              title: section.title,
              previous: section.id != null
                  ? before[section.id]
                  : sameSeason &&
                        sections.length == 1 &&
                        previous!.sections.length == 1 &&
                        previous.sections.single.id == null
                  ? previous.sections.single
                  : null,
            ),
      ]),
      cid,
    );
  }

  final VideoDetailData _video;
  String? get video => _video.bvid;
  final EpisodeSeries<Part> parts;
  final List<EpisodeSeries<EpisodeItem>> sections;
  final int cid;
  late final int partIndex = max(
    0,
    parts.items.indexWhere((e) => e.cid == cid),
  );
  late final ({int section, int episode, int? seasonCid}) cursor = _locate();

  EpisodeDirectory at(int cid) =>
      EpisodeDirectory._(_video, parts, sections, cid);

  ({int section, int episode, int? seasonCid}) _locate() {
    var best = (section: 0, episode: 0, seasonCid: _video.cid);
    var score = -1;
    for (final (s, section) in sections.indexed) {
      for (final (i, episode) in section.items.indexed) {
        final rank = episode.cid != null && episode.cid == _video.cid
            ? 3
            : episode.cid == cid
            ? 2
            : episode.bvid != null && episode.bvid == _video.bvid
            ? 1
            : 0;
        if (rank <= score) continue;
        score = rank;
        best = (
          section: s,
          episode: i,
          seasonCid: rank > 0 ? episode.cid ?? _video.cid : _video.cid,
        );
        if (rank == 3) return best;
      }
    }
    return best;
  }

  EpisodeSeries<BaseEpisodeItem>? series({required bool season}) =>
      season ? sections.elementAtOrNull(cursor.section) : parts;

  EpisodeDirectory rotate({required bool season, Random? random}) {
    if (series(season: season)?.items.isNotEmpty != true) return this;
    if (!season) {
      return EpisodeDirectory._(_video, parts._rotate(random), sections, cid);
    }
    final updated = List.of(sections);
    final index = cursor.section;
    updated[index] = updated[index]._rotate(random);
    return EpisodeDirectory._(_video, parts, List.unmodifiable(updated), cid);
  }
}
