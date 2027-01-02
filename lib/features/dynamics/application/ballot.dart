import 'dart:async';
import 'dart:math';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/dynamics/vote_model.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef SubmitVote = FutureOr<LoadingState<VoteInfo>> Function(Set<int>, bool);

/// Keep ordered choices so picking past the limit replaces the oldest one.
/// The in-flight receipt always corresponds to the exact submitted choices.
final class Ballot {
  Ballot(
    VoteInfo info, {
    required this.submit,
    required this.current,
    DateTime Function()? clock,
  }) : _now = clock ?? DateTime.now,
       _info = info,
       _valid = info.options.map((o) => o.optIdx).whereType<int>().toSet(),
       _selected = signal(Set<int>.unmodifiable(info.myVotes ?? const <int>[])),
       _finished = info.myVotes?.isNotEmpty == true {
    limit = (info.choiceCnt ?? _valid.length).clamp(0, _valid.length);
    fractions = _fractions(info.options);
  }

  final DateTime Function() _now;
  final SubmitVote submit;
  final bool Function() current;
  final Set<int> _valid;
  final Signal<Set<int>> _selected;
  final _busy = signal(false);
  bool _finished;
  VoteInfo _info;
  late final int limit;
  late List<double> fractions;
  Set<int> get selected => _selected.value;
  bool get busy => _busy.value;
  VoteInfo get info => _info;

  bool get enabled =>
      current() &&
      !_finished &&
      limit > 0 &&
      (_info.endTime ?? 0) > _now().millisecondsSinceEpoch ~/ 1000;

  void toggle(int option) {
    if (!enabled || busy || !_valid.contains(option)) return;
    final next = _selected.peek().toSet();
    if (!next.remove(option)) {
      if (next.length >= limit) next.remove(next.first);
      next.add(option);
    }
    _selected.value = Set.unmodifiable(next);
  }

  Future<Failure?> send({required bool anonymous}) async {
    if (!enabled || busy || selected.isEmpty) return null;
    final choices = selected;
    _busy.value = true;
    try {
      final result = await submit(choices, anonymous);
      if (!current()) return null;
      if (result is Failure) return result;
      if (result case Success(:final response)) {
        _finished = true;
        _info = response;
        fractions = _fractions(response.options);
        if (response.myVotes case final votes? when votes.isNotEmpty) {
          _selected.value = Set.unmodifiable(votes);
        }
      }
      return null;
    } on Failure catch (error) {
      return current() ? error : null;
    } catch (_) {
      return current()
          ? Failure(tr('http.response.invalid'), kind: FailureKind.malformed)
          : null;
    } finally {
      _busy.value = false;
    }
  }

  static List<double> _fractions(List<Option> options) {
    final total = options.fold(0, (sum, opt) => sum + max(0, opt.cnt));
    if (total == 0) return List.filled(options.length, 0);
    return options
        .map((opt) => max(0, opt.cnt) / total)
        .toList(growable: false);
  }
}
