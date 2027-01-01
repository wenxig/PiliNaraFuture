import 'package:pilinarafuture/features/video/domain/directory.dart';
import 'package:pilinarafuture/models/common/video/play_repeat.dart';
import 'package:pilinarafuture/models_new/media_list/media_list.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';

/// The boundary between adjacent-item selection and the player. A missing
/// page must be read before deciding to wrap, stop or open recommendations.
sealed class EpisodeMove {
  const EpisodeMove();
}

enum EpisodeEdge implements EpisodeMove { stop, replay, related, readPage }

final class PlayEpisode extends EpisodeMove {
  const PlayEpisode(this.item, {this.prefetch = false});
  final BaseEpisodeItem item;
  final bool prefetch;
}

/// Shared by offline downloads, series and multipart playback. An unknown
/// current index starts at the head when advancing, never at an invalid slot.
int? adjacentIndex(
  int index,
  int length, {
  required bool forward,
  required bool cycle,
}) {
  if (length == 0) return null;
  final next = index + (forward ? 1 : -1);
  if (next >= 0 && next < length) return next;
  if (!cycle) return null;
  return forward ? 0 : length - 1;
}

final class EpisodePath {
  const EpisodePath({
    required this.directory,
    required this.video,
    required this.cid,
    required this.repeat,
    required this.related,
    this.media,
    this.shuffle = false,
    this.canRead = false,
  });

  final EpisodeDirectory directory;
  final String video;
  final int cid;
  final PlayRepeat repeat;
  final bool related;
  final List<MediaListItemModel>? media;
  final bool shuffle;
  final bool canRead;

  EpisodeMove move({required bool forward}) {
    final parts = directory.parts;
    final step = forward ? 1 : -1;
    final loaded = directory.video == video;
    final hasParts = loaded && parts.items.length > 1;
    final hasSeason =
        loaded && directory.sections.any((s) => s.items.isNotEmpty);
    final rows = media;
    if (hasParts) {
      final index = parts.items.indexWhere((e) => e.cid == cid);
      final part = _from(parts.items, index + step, step);
      if (part != null) return PlayEpisode(part);
      if (rows == null && !hasSeason) {
        return _end(
          forward,
          shuffled: parts.order.isShuffle,
          restart: () =>
              _from(parts.items, forward ? 0 : parts.items.length - 1, step),
        );
      }
    }
    if (rows != null) {
      final target = loaded ? directory.cursor.seasonCid ?? cid : cid;
      final index = rows.indexWhere((e) => e.bvid == video || e.cid == target);
      final start = index + step;
      for (var i = start; i >= 0 && i < rows.length; i += step) {
        final item = rows[i];
        if (!_playable(item)) continue;
        final atEdge = forward ? i == rows.length - 1 : i == 0;
        return PlayEpisode(item, prefetch: canRead && atEdge);
      }
      if (canRead) return EpisodeEdge.readPage;
      return _end(
        forward,
        shuffled: shuffle,
        empty: rows.isEmpty,
        restart: () => _from(rows, forward ? 0 : rows.length - 1, step),
      );
    }
    if (hasSeason) {
      final cursor = directory.cursor;
      final sections = directory.sections;
      final section = sections[cursor.section];
      final item = section.items[cursor.episode];
      final found = item.cid == cursor.seasonCid || item.bvid == video;
      if (!found && !forward && repeat != PlayRepeat.listCycle) {
        return EpisodeEdge.stop;
      }
      final adjacent = _season(
        forward,
        found ? cursor.section : null,
        found ? cursor.episode : null,
      );
      if (adjacent != null) return PlayEpisode(adjacent);
      return _end(
        forward,
        shuffled: section.order.isShuffle,
        restart: () => _season(forward, null, null),
      );
    }
    return _end(forward, empty: true);
  }

  /// Walk only as far as the nearest playable row, never flatten a season.
  EpisodeItem? _season(bool forward, int? section, int? episode) {
    final sections = directory.sections;
    final step = forward ? 1 : -1;
    for (
      var s = section ?? (forward ? 0 : sections.length - 1);
      s >= 0 && s < sections.length;
      s += step
    ) {
      final items = sections[s].items;
      final start = s == section
          ? episode! + step
          : (forward ? 0 : items.length - 1);
      final item = _from(items, start, step);
      if (item != null) return item;
    }
    return null;
  }

  bool _playable(BaseEpisodeItem item) =>
      item.cid != null &&
      item.cid != cid &&
      (item is! MediaListItemModel || item.type == null || item.type == 2);

  T? _from<T extends BaseEpisodeItem>(List<T> items, int start, int step) {
    for (var i = start; i >= 0 && i < items.length; i += step) {
      final item = items[i];
      if (_playable(item)) return item;
    }
    return null;
  }

  EpisodeMove _end(
    bool forward, {
    bool shuffled = false,
    bool empty = false,
    BaseEpisodeItem? Function()? restart,
  }) {
    if (shuffled) return EpisodeEdge.stop;
    if (repeat == PlayRepeat.listCycle) {
      if (restart?.call() case final item?) return PlayEpisode(item);
      if (forward && empty) return EpisodeEdge.replay;
    }
    if (forward && repeat == PlayRepeat.autoPlayRelated && related) {
      return EpisodeEdge.related;
    }
    return EpisodeEdge.stop;
  }
}
