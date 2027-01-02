import 'dart:convert';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';
import 'package:pilinarafuture/models/dynamics/vote_model.dart';

typedef GradeSender = Future<LoadingState<void>> Function(int, int);
typedef VoteSender = Future<LoadingState<VoteInfo>> Function(int, int);

sealed class FeaturedDanmakuCue {
  FeaturedDanmakuCue(this.start, Map<String, dynamic> data)
    : end = start + (data['duration'] as int? ?? 5000),
      x = ((data['posX_2'] as num? ?? 50) / 50 - 1).clamp(-1, 1),
      y = ((data['posY_2'] as num? ?? 50) / 50 - 1).clamp(-1, 1);

  static FeaturedDanmakuCue? parse(
    CommandDm command, {
    GradeSender? submitGrade,
    VoteSender? submitVote,
  }) {
    try {
      return switch (command.command) {
        '#GRADE#' when submitGrade != null => GradeCue(
          command.progress,
          jsonDecode(command.extra) as Map<String, dynamic>,
          submitGrade,
        ),
        '#VOTE#' => VoteCue(
          command.progress,
          jsonDecode(command.extra) as Map<String, dynamic>,
          submitVote,
        ),
        _ => null,
      };
    } catch (_) {
      // An unsupported or malformed card must not hide its neighbours.
      return null;
    }
  }

  final int start;
  final double x, y;
  int end;
  bool dismissed = false;
  bool pending = false;
  static const _cancelled = Failure(null, kind: FailureKind.cancelled);
}

final class VoteCue extends FeaturedDanmakuCue {
  VoteCue(super.start, super.data, this._send)
    : id = data['vote_id'] as int,
      title = data['question'] as String,
      total = data['cnt'] as int,
      selected = data['my_vote'] as int? ?? 0,
      options = [
        for (final o in data['options'] as List)
          Option.fromJson({
            'opt_idx': o['idx'] as int,
            'opt_desc': o['desc'] as String,
            'cnt': o['cnt'] as int,
          }),
      ];
  final VoteSender? _send;
  final int id;
  final String title;
  int total, selected;
  List<Option> options;

  Future<LoadingState<void>> vote(int index) async {
    final send = _send;
    if (pending ||
        selected != 0 ||
        dismissed ||
        send == null ||
        !options.any((o) => o.optIdx == index)) {
      return FeaturedDanmakuCue._cancelled;
    }
    pending = true;
    try {
      final result = await send(id, index);
      return result.mapSuccess<void>((receipt) {
        selected = index;
        total = receipt.joinNum;
        options = receipt.options;
      });
    } finally {
      pending = false;
    }
  }
}

final class GradeCue extends FeaturedDanmakuCue {
  GradeCue(super.start, super.data, this._submit)
    : id = data['grade_id'] as int,
      title = data['msg'] as String,
      count = data['count'] as int,
      average = (data['avg_score'] as num).toDouble(),
      score = data['mid_score'] as int? ?? 0,
      summaryDuration = data['summary_duration'] as int? ?? 5000;
  final GradeSender _submit;
  final int id, summaryDuration;
  final String title;
  int count, score;
  double average;
  Future<LoadingState<void>> rate(int points) async {
    if (pending ||
        score > 0 ||
        dismissed ||
        points < 2 ||
        points > 10 ||
        points.isOdd) {
      return FeaturedDanmakuCue._cancelled;
    }
    pending = true;
    final oldEnd = end;
    end += summaryDuration;
    try {
      final result = await _submit(id, points);
      if (result.isSuccess) {
        average = (average * count + points) / (count + 1);
        count++;
        score = points;
      }
      return result;
    } finally {
      pending = false;
      if (score == 0) end = oldEnd;
    }
  }
}

/// Preserve wire order for overlapping cards. A normal playback callback
/// within a stable interval never scans the list or creates a new iterable.
final class FeaturedTrack {
  FeaturedTrack(this._cues);
  final List<FeaturedDanmakuCue> _cues;
  FeaturedDanmakuCue? _active;
  int? _from;
  int? _until;

  FeaturedDanmakuCue? at(int ms) {
    final previous = _active;
    if (_from != null &&
        ms >= _from! &&
        (_until == null || ms < _until!) &&
        (previous == null || (!previous.dismissed && ms < previous.end))) {
      return previous;
    }
    _from = ms;
    _until = null;
    for (final cue in _cues) {
      if (cue.dismissed || ms >= cue.end) continue;
      final boundary = ms < cue.start ? cue.start : cue.end;
      if (_until == null || boundary < _until!) _until = boundary;
      if (ms >= cue.start) return _active = cue;
    }
    return _active = null;
  }
}
