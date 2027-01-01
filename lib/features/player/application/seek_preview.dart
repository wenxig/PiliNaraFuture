import 'dart:async';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/models_new/video/video_shot/data.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef PreviewSource = ({String bvid, int cid});

/// One storyboard per playback source. Prefetching and dragging share the
/// same read while the displayed tile always follows the latest finger.
final class SeekPreview {
  SeekPreview(this._read);

  final Future<LoadingState<VideoShotData>> Function(PreviewSource source)
  _read;
  final _frame = signal<LoadingState<PreviewTile>?>(null);
  ReadonlySignal<LoadingState<PreviewTile>?> get frame => _frame;

  PreviewSource? _source;
  VideoShotData? _data;
  int? _cursor;
  int _revision = 0;
  bool _pending = false;
  bool _failed = false;
  TraceSpan? _span;

  void _select(PreviewSource source) {
    if (_source == source) return;
    clear();
    _source = source;
  }

  void prepare(PreviewSource source) {
    _select(source);
    _ensureLoaded(source);
  }

  void _ensureLoaded(PreviewSource source) {
    if (!_pending && !_failed && _data == null) {
      _pending = true;
      unawaited(_load(source, _revision));
    }
  }

  Future<void> _load(PreviewSource source, int revision) async {
    _span = appPerformance.begin(Operation.seekPreview);
    VideoShotData? result;
    try {
      result = (await _read(source)).dataOrNull;
    } catch (_) {
      // A missing storyboard should never interrupt a seek or playback.
    }
    if (revision != _revision) return;
    _span?.end(result == null ? Outcome.failed : Outcome.success);
    _span = null;
    _pending = false;
    _data = result;
    _failed = result == null && _cursor != null;
    _publish();
  }

  void show(PreviewSource source, int seconds) {
    _select(source);
    if (_cursor == seconds) return;
    _cursor = seconds;
    _ensureLoaded(source);
    _publish();
  }

  void _publish() {
    final cursor = _cursor;
    final data = _data;
    _frame.value = cursor == null || _failed
        ? null
        : data == null
        ? LoadingState.loading()
        : Success(data.at(cursor));
  }

  void hide() {
    _cursor = null;
    _frame.value = null;
    // Allow one retry on the next gesture, never one per drag tick.
    _failed = false;
  }

  void clear() {
    _revision++;
    _span?.end(Outcome.cancelled);
    _span = null;
    _source = null;
    _data = null;
    _pending = false;
    hide();
  }
}
