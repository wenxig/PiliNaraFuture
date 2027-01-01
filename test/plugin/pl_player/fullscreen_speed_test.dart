import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/common/widgets/progress_bar/audio_video_progress_bar.dart';
import 'package:pilinarafuture/common/widgets/progress_bar/segment_progress_bar.dart';
import 'package:pilinarafuture/features/player/application/bandwidth.dart';
import 'package:pilinarafuture/features/player/domain/layout.dart';
import 'package:pilinarafuture/features/player/presentation/download_speed.dart';
import 'package:pilinarafuture/features/player/presentation/playback_time.dart';
import 'package:pilinarafuture/features/player/presentation/progress_track.dart';
import 'package:pilinarafuture/features/segments/application/policy.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/platform/environment.dart';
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
  bool showViewPoints = false;
  @override
  final position = signal(0);
  @override
  bool get showDmChart => false;
  @override
  Null get videoPlayerController => null;
  @override
  final bandwidth = ValueNotifier<TransferRate?>(null);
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

class _Video extends Fake implements ProgressMarkers {
  @override
  bool get isFileSource => false;
  @override
  final showDmTrendChart = signal(false);
  @override
  final Signal<bool> showVP = signal(false);
  @override
  final viewPointList = const [
    ViewPointSegment(end: .5, title: 'a', from: 0, to: 50),
    ViewPointSegment(end: 1, title: 'b', from: 50, to: 100),
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadChineseStrings);

  testWidgets(
    'a compact track never claims scrubs, chapters update independently of PiP',
    (tester) async {
      final player = _Player()..showViewPoints = true;
      final video = _Video();
      final anim = AnimationController(vsync: tester);
      addTearDown(anim.dispose);
      Future<void> draw({bool compact = true, bool pip = false}) =>
          tester.pumpWidget(
            MaterialApp(
              home: Align(
                child: PlaybackTrack(
                  controller: player,
                  markers: video,
                  primary: Colors.amber,
                  isPipMode: pip,
                  controls: compact ? null : anim,
                ),
              ),
            ),
          );
      await draw();
      ProgressBar bar() => tester.widget<ProgressBar>(find.byType(ProgressBar));
      expect(bar().thumbRadius, 2.5);
      expect(bar().onSeek, isNull);
      expect(bar().onHoverStart, isNull);
      player.position.value = 25;
      await tester.pump();
      expect(
        tester
            .widget<ViewPointDividerBar>(find.byType(ViewPointDividerBar))
            .progress,
        .25,
      );
      player.duration.value = 0;
      await tester.pump();
      expect(
        tester
            .widget<ViewPointDividerBar>(find.byType(ViewPointDividerBar))
            .progress,
        0,
      );
      player.duration.value = 100;
      video.showVP.value = true;
      await tester.pump();
      expect(find.byType(ViewPointSegmentProgressBar), findsOneWidget);
      expect(find.byType(ViewPointDividerBar), findsNothing);
      await draw(pip: true);
      expect(find.byType(ViewPointSegmentProgressBar), findsNothing);
      await draw(compact: false);
      expect(bar().onSeek, isNotNull);
      expect(bar().onDragStart, isNotNull);
      expect(bar().onHoverStart != null, PlatformUtils.isDesktop);
      expect(
        tester
                .widget<ViewPointSegmentProgressBar>(
                  find.byType(ViewPointSegmentProgressBar),
                )
                .onSeek !=
            null,
        PlatformUtils.isDesktop,
      );
    },
  );

  testWidgets('both clock lines follow live scaling, including an overrun', (
    tester,
  ) async {
    Future<void> draw(double scale, {double width = 360}) => tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Center(
            child: SizedBox(
              width: width,
              child: const Align(
                child: PlaybackTime(position: '123:45:56', duration: '09:45'),
              ),
            ),
          ),
        ),
      ),
    );
    final clock = find.byType(PlaybackTime);
    await draw(1);
    final height = tester.getSize(clock).height;
    await draw(2);
    expect(tester.getSize(clock).height, greaterThan(height));
    expect(
      find.bySemanticsLabel(tr('player.playbackTime', ['123:45:56', '09:45'])),
      findsOneWidget,
    );
    await draw(3, width: 42);
    expect(tester.getSize(clock).width, lessThanOrEqualTo(42));
    expect(tester.takeException(), isNull);
  });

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
              rightControlInset: 90,
              animCtr: animation,
              controller: player,
              markers: _Video(),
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
