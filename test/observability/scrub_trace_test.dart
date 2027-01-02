import 'package:flutter_test/flutter_test.dart';

import '../../tool/performance/phone_player.dart';
import '../../tool/performance/scrub_trace.dart';

void main() {
  test('local overlay has visible left, reverse and fixed markers in both directions', () {
    final items = scrubMarkers().elems;
    expect(items.map((e) => e.idStr).toSet().length, items.length);
    final markers = items.where((e) => e.progress == 14000);
    expect(markers.map((e) => e.mode), [1, 6, 5]);
    expect(markers.map((e) => e.color).toSet().length, 3);
    expect(markers.every((e) => e.weight >= 10), true);
  });
  test(
    'trace separates pointer previews, a commit, and late decoder samples',
    () {
      final trace = ScrubTrace(20000, paused: true, full: false);
      for (final ms in [20000, 18212, 17664, 18000]) {
        trace.observe((ms: ms, preview: true, replace: true));
      }
      trace
        ..observe((ms: 18012, preview: false, replace: true))
        ..observe((ms: 18014, preview: false, replace: false));
      final data = trace.result(
        mediaMs: 18014,
        seeks: 1,
        previewing: false,
        playing: false,
      );
      expect(data['targetMs'], 18012);
      expect(data['updates'], 1);
      expect(data['lastPreviewMs'], 18000);
      expect(data['previewFrames'], 4);
      expect(data['increasing'], 1);
      expect(data['decreasing'], 2);
      expect(data['mediaMs'], 18014);
    },
  );
  test('cancellation records no seek when real position is restored', () {
    final trace = ScrubTrace(20100, paused: true, full: true)
      ..observe((ms: 24000, preview: true, replace: true))
      ..cancelled = true
      ..observe((ms: 20100, preview: false, replace: true));
    final data = trace.result(
      mediaMs: 20100,
      seeks: 0,
      previewing: false,
      playing: false,
    );
    expect(data['seeks'], 0);
    expect(data['cancelled'], true);
    expect(data['targetMs'], data['originMs']);
  });
}
