import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/badge.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/video_progress_indicator.dart';
import 'package:pilinarafuture/common/widgets/video_card/watch_progress.dart';

void main() {
  List<Widget> render(int? seconds, int? duration, {bool history = false}) =>
      watchProgress(
        colors: const ColorScheme.light(),
        progress: seconds,
        duration: duration,
        completed: 'done',
        showUnstarted: history,
      ).toList();

  test('an unwatched item keeps its list-specific label', () {
    expect((render(0, 3600).single as PBadge).text, '01:00:00');
    expect(
      (render(null, 60, history: true).single as PBadge).text,
      '00:00/01:00',
    );
    expect(render(0, null), isEmpty);
  });

  test('compact profile cards show the same text without a progress bar', () {
    final badge =
        watchProgress(
              colors: const ColorScheme.light(),
              progress: 10,
              duration: 60,
              completed: 'done',
              compact: true,
            ).single
            as PBadge;
    expect(badge.text, '00:10/01:00');
    expect(badge.bottom, 6);
  });

  test('malformed durations do not yield an invalid progress bar', () {
    double ratio(List<Widget> items) =>
        ((items.last as Positioned).child as VideoProgressIndicator).progress;
    expect(ratio(render(8, 10)), .8);
    expect(ratio(render(15, 10)), 1);
    expect(ratio(render(-1, null)), 1);
    expect((render(-1, 20).first as PBadge).text, 'done');
    expect(render(3, 0).single, isA<PBadge>());
    expect(render(3, null).single, isA<PBadge>());
  });
}
