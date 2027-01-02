import 'dart:async';

import 'package:pilinarafuture/domain/latest_intent.dart';
import 'package:pilinarafuture/features/subtitles/application/library.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/subtitle.dart';
import 'package:pilinarafuture/state/signals.dart';

typedef ResolvedSubtitle = ({String uri, String? title, String language});
typedef SubtitleOutput = ({
  bool Function() current,
  Future<void> Function(ResolvedSubtitle? track, {required bool secondary})
  write,
});

final class _Lane {
  _Lane(int index) : selected = signal(index);
  final Signal<int> selected;
  final intent = LatestIntent();
  int? pending;
  void reset(int index) {
    intent.cancel();
    pending = null;
    selected.value = index;
  }
}

/// Resolution can overlap on both lanes, but decoder commands execute in order.
/// -1 means the initial language preference has not yet been evaluated. Zero
/// disables a lane. Positive indices refer to the current source's track list.
final class SubtitleSession {
  SubtitleSession({
    required this.library,
    required this.output,
    required this.failed,
  });
  final SubtitleLibrary library;
  final SubtitleOutput? Function() output;
  final void Function(Type) failed;
  final tracks = ListSignal<Subtitle>([]);
  final _primary = _Lane(-1);
  final _secondary = _Lane(0);
  final _defaults = LatestIntent();
  ReadonlySignal<int> get primary => _primary.selected;
  ReadonlySignal<int> get secondary => _secondary.selected;
  bool get active => primary.value > 0 || secondary.value > 0;
  bool _manual = false;
  int _source = 0;
  Future<void> _tail = Future.value();

  void reset() {
    _source++;
    _manual = false;
    _defaults.cancel();
    _primary.reset(-1);
    _secondary.reset(0);
    tracks.clear();
    library.clear();
  }

  /// A quality switch or restored window can replace the native subtitle
  /// tracks without changing the catalog. Reapply both pending selections.
  Future<void> restore() async {
    final first = _primary.pending ?? primary.peek();
    final second = _secondary.pending ?? secondary.peek();
    await Future.wait([
      _apply(_primary, first),
      _apply(_secondary, second),
    ]);
  }

  void beginDiscovery() {
    if (primary.peek() == -1) _primary.selected.value = 0;
  }

  /// An import can win the race with a remote catalog or a system volume
  /// query. Keep existing indices and respect that explicit selection.
  Future<void> offer(
    List<Subtitle> entries, {
    required FutureOr<bool> Function(Subtitle) prefer,
  }) async {
    if (entries.isEmpty) return;
    final start = tracks.length;
    tracks.addAll(entries);
    if (_manual || start > 0) return;
    final current = _defaults.begin();
    final enable = await prefer(entries.first);
    if (current() && !_manual) await _apply(_primary, enable ? 1 : 0);
  }

  Future<void> add(Subtitle track, SubtitleAsset asset) {
    library.remember(track, asset);
    tracks.add(track);
    return select(tracks.length);
  }

  Future<void> select(int index, {bool secondary = false}) {
    if (index < 0 || index > tracks.length) return Future.value();
    if (!secondary) {
      _manual = true;
      _defaults.cancel();
    }
    return _apply(secondary ? _secondary : _primary, index);
  }

  Future<void> _apply(_Lane lane, int index) async {
    final secondary = identical(lane, _secondary);
    final generation = _source;
    final output = this.output();
    if (output == null) return;
    final latest = lane.intent.begin();
    final entry = index <= 0 ? null : tracks[index - 1];
    lane.pending = index;
    bool bound() =>
        generation == _source &&
        output.current() &&
        (entry == null ||
            index <= tracks.length && identical(tracks[index - 1], entry));
    bool current() => latest() && bound();

    try {
      ResolvedSubtitle? caption;
      if (entry != null && !(secondary && _conflicts(index))) {
        final asset = await library.resolve(entry);
        if (!current() || asset == null) return;
        caption = (uri: asset.uri, title: entry.lanDoc, language: entry.lan);
      }
      if (!current()) return;
      final queued = _tail.then((_) async {
        if (!current()) return;
        if (!secondary && index > 0 && this.secondary.peek() == index) {
          await output.write(null, secondary: true);
          if (!bound()) return;
          _secondary.selected.value = 0;
          if (!current()) return;
        }
        final disabled = secondary && (caption == null || _conflicts(index));
        await output.write(disabled ? null : caption, secondary: secondary);
        // If a successor is still downloading, the UI should reflect what
        // the decoder actually installed, including on successor failure.
        if (bound() && (index >= 0 || lane.selected.peek() == -1)) {
          lane.selected.value = disabled ? 0 : index;
        }
      });
      _tail = queued.catchError((Object _) {});
      await queued;
    } catch (error) {
      if (current()) failed(error.runtimeType);
    } finally {
      if (latest()) lane.pending = null;
    }
  }

  bool _conflicts(int index) =>
      index > 0 && (index == primary.peek() || index == _primary.pending);
}
