import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/audio_video_progress_bar.dart';
import 'package:pilinarafuture/pages/setting/widgets/settings_slider.dart';

void main() {
  testWidgets('semantic seeks use milliseconds and clamp to the media', (
    t,
  ) async {
    final positions = <int>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProgressBar(
            progress: 300,
            total: 600,
            onSeek: positions.add,
            baseBarColor: Colors.grey,
            progressBarColor: Colors.blue,
            bufferedBarColor: Colors.grey,
            thumbColor: Colors.blue,
            thumbGlowColor: Colors.blue,
          ),
        ),
      ),
    );
    final bar = t.renderObject<RenderProgressBar>(find.byType(ProgressBar));
    bar
      ..increaseAction()
      ..decreaseAction();
    expect(positions, [330000, 300000]);
    for (var i = 0; i < 12; i++) {
      bar.decreaseAction();
    }
    expect(positions.last, 0);
  });

  testWidgets('another finger cannot commit the slider draft', (t) async {
    final commits = <double>[];
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(
            child: SettingsSlider(
              value: .5,
              max: 1,
              onCommit: commits.add,
            ),
          ),
        ),
      ),
    );
    final center = t.getCenter(find.byType(Slider));
    final first = await t.startGesture(center);
    await first.moveBy(const Offset(100, 0));
    await t.pump();
    final second = await t.startGesture(center + const Offset(100, 0));
    await second.up();
    await t.pump();
    expect(commits, isEmpty);
    await first.up();
    await t.pumpAndSettle();
    expect(commits, hasLength(1));
  });
}
