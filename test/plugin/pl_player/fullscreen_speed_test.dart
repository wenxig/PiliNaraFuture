import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/progress_bar/audio_video_progress_bar.dart';
import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/features/player/presentation/download_speed.dart';
import 'package:pilinarafuture/features/segments/application/policy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/widgets/bottom_control.dart';
import 'package:pilinarafuture/state/signals.dart';

class _Disabled extends Fake implements SegmentPolicy {
  @override
  bool get enableBlock => false;
}

class _Player extends Fake implements PlPlayerController {
  @override
  final Signal<bool> isFullScreen = signal(false);
  @override
  final fullscreenLayout = signal(FullscreenLayout.defaults(isMobile: true));
  @override
  bool get usesFullscreenLayout => isFullScreen.value;
  @override
  final blockConfig = _Disabled();
  @override
  bool get showViewPoints => false;
  @override
  Null get videoPlayerController => null;
  @override
  final showControls = signal(true);
  @override
  final showDesktopProgressFeedback = signal(false);
  @override
  final buffered = signal(0);
  @override
  final duration = signal(100);
  @override
  int get progress => 0;
  @override
  void onDesktopProgressHoverEnd() {}
}

class _Video extends Fake implements VideoDetailController {
  @override
  bool get isFileSource => false;
  @override
  final showDmTrendChart = signal(false);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadChineseStrings);

  testWidgets('同一底栏仅在全屏时显示网速，退出全屏后移除', (tester) async {
    final player = _Player();
    final animation = AnimationController(vsync: tester);
    addTearDown(animation.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            width: 320,
            child: BottomControl(
              maxWidth: 320,
              rightControlInset: 90,
              animCtr: animation,
              controller: player,
              videoDetailController: _Video(),
              buildBottomControl: () => Wrap(
                children: List.filled(6, const SizedBox(width: 90, height: 44)),
              ),
            ),
          ),
        ),
      ),
    );
    final speed = find.byType(PlaybackDownloadSpeed);
    expect(speed, findsNothing);
    for (var i = 0; i < 2; i++) {
      player.isFullScreen.value = true;
      await tester.pumpAndSettle();
      expect(speed, findsOneWidget);
      final bar = tester.getRect(find.byType(ProgressBar));
      final edge = tester.getRect(find.byType(BottomControl)).right;
      expect(tester.getRect(speed).right, edge - 90 - 34 - 8);
      player.fullscreenLayout.value = FullscreenLayout.legacy(
        isMobile: true,
        showScreenshot: false,
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(speed).right, bar.right);
      expect(tester.getRect(speed).bottom, bar.top - 4);
      player.fullscreenLayout.value = FullscreenLayout.legacy(
        isMobile: true,
        lockOnRight: true,
        showScreenshot: false,
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(speed).right, edge - 90 - 34 - 8);
      player.isFullScreen.value = false;
      await tester.pumpAndSettle();
      expect(speed, findsNothing);
    }
  });
}
