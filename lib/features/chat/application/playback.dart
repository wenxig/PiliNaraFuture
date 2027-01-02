import 'package:pilinarafuture/features/chat/application/transcripts.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/utils/duration_utils.dart';

abstract interface class ChatPlayback {
  bool get active;
  int get aid;
  String get bvid;
  int get cid;
  int get durationSeconds;
  String? get subtitleUrl;
  VideoDetailData? get details;
  Future<void> seek(Duration time);
  Future<bool> switchPart(Part part, Duration time);
}

enum ChatJump {
  moved,
  changedPart,
  missingPart,
  outsidePart,
  outsideVideo,
  unableToSwitch,
  unavailable,
}

String partDuration(int? seconds) => seconds == null || seconds <= 0
    ? ''
    : DurationUtils.formatDuration(seconds);

String partTitle(Part part, int page, {String? fallback}) {
  final label = part.part?.trim();
  return label != null && label.isNotEmpty ? label : fallback ?? '第$page分P';
}

/// Keep explicit numbers, including a reversed or sparse playlist. Missing
/// numbers fall back to their position, just as in the original player.
final class ChatParts {
  ChatParts(List<Part>? items)
    : all = List.unmodifiable(items ?? const <Part>[]),
      _max = items?.length ?? 0 {
    for (final (index, part) in all.indexed) {
      final number = pageOf(part, index);
      if (number > _max) _max = number;
      _number[part] ??= number;
      _byNumber[number] ??= part;
      if (part.cid case final id?) _byId[id] ??= part;
    }
  }

  final List<Part> all;
  final _number = Map<Part, int>.identity();
  final _byNumber = <int, Part>{};
  final _byId = <int, Part>{};
  int _max;
  int get maxPage => _max > 0 ? _max : 1;

  int pageOf(Part part, [int? fallbackIndex]) {
    final page = part.page;
    if (page != null && page > 0) return page;
    if (fallbackIndex != null) return fallbackIndex + 1;
    return _number[part] ?? 1;
  }

  Part? current(int cid) => _byId[cid] ?? all.firstOrNull;
  Part? find(int number) {
    if (number < 1) return null;
    return _byNumber[number] ?? all.elementAtOrNull(number - 1);
  }

  List<PartRequest> select(Iterable<Part> parts, Set<int> loaded) {
    final requests = <PartRequest>[];
    final seen = <int>{};
    for (final part in parts) {
      final id = part.cid;
      if (id == null || loaded.contains(id) || !seen.add(id)) continue;
      final page = pageOf(part);
      requests.add((
        cid: id,
        page: page,
        title: partTitle(part, page),
        duration: part.duration,
      ));
    }
    return requests..sort((a, b) => a.page.compareTo(b.page));
  }

  Future<ChatJump> jump(ChatPlayback playback, int seconds, {int? page}) async {
    if (!playback.active) return .unavailable;
    if (seconds < 0) return .outsideVideo;
    final time = Duration(seconds: seconds);
    if (page != null && all.length > 1) {
      final target = find(page);
      if (target == null || target.cid == null) return .missingPart;
      if (target.cid != playback.cid) {
        final length = target.duration ?? 0;
        if (length > 0 && seconds > length) return .outsidePart;
        return await playback.switchPart(target, time)
            ? .changedPart
            : .unableToSwitch;
      }
    }
    final length = playback.durationSeconds;
    if (length > 0 && seconds > length) return .outsideVideo;
    await playback.seek(time);
    return .moved;
  }
}
