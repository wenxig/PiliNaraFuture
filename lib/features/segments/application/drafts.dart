import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models/common/sponsor_block/post_segment_model.dart';
import 'package:pilinarafuture/models_new/sponsor_block/segment_item.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef SegmentTarget = ({String bvid, int cid});
typedef SubmitSegments = Future<LoadingState<List<SegmentItemModel>>> Function({
  required String bvid,
  required int cid,
  required double videoDuration,
  required List<PostSegmentModel> segments,
});

/// Only this playback session retains drafts. Moving between parts never
/// changes a pending request's subject or discards unsent edits.
final class SegmentDrafts {
  SegmentDrafts(this._submit);
  final SubmitSegments _submit;
  final _drafts = <SegmentTarget, SegmentDraft>{};

  SegmentDraft edit(SegmentTarget target, double position) {
    final draft = _drafts.putIfAbsent(
      target,
      () => SegmentDraft._(target, _submit),
    );
    if (draft._rows.peek().isEmpty) draft.add(position);
    return draft;
  }
}

final class SegmentDraft {
  SegmentDraft._(this.target, this._submit);
  final SegmentTarget target;
  final SubmitSegments _submit;
  final _rows = signal<List<PostSegmentModel>>(const []);
  final _posting = signal(false);
  List<PostSegmentModel> get rows => _rows.value;
  bool get posting => _posting.value;

  void add(double end) {
    _rows.value = List.unmodifiable([
      PostSegmentModel.initial(end),
      ..._rows.peek(),
    ]);
  }

  void change(PostSegmentModel previous, PostSegmentModel? value) {
    final before = _rows.peek();
    final index = before.indexOf(previous);
    if (index < 0) return;
    _rows.value = List.unmodifiable([
      ...before.take(index),
      ?value,
      ...before.skip(index + 1),
    ]);
  }

  Future<LoadingState<List<SegmentItemModel>>?> submit(double duration) async {
    final snapshot = _rows.peek();
    if (_posting.peek() || snapshot.isEmpty) return null;
    _posting.value = true;
    try {
      final result = await _submit(
        bvid: target.bvid,
        cid: target.cid,
        videoDuration: duration,
        segments: snapshot,
      );
      if (result.isSuccess) {
        final sent = snapshot.toSet();
        _rows.value = List.unmodifiable(
          _rows.peek().where((row) => !sent.contains(row)),
        );
      }
      return result;
    } finally {
      _posting.value = false;
    }
  }
}
