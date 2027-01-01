import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/player/presentation/window.dart';
import 'package:pilinarafuture/features/player/presentation/window_transition.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/download_playback.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';
import 'package:pilinarafuture/models_new/video/video_detail/stat_detail.dart';
import 'package:pilinarafuture/pages/common/common_intro_controller.dart';
import 'package:pilinarafuture/pages/video/chat.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/discussion.dart';
import 'package:pilinarafuture/playback/mini_player.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/models/data_source.dart';
import 'package:pilinarafuture/plugin/pl_player/models/data_status.dart';
import 'package:pilinarafuture/services/download/download_library_service.dart';
import 'package:pilinarafuture/services/live_pip_overlay_service.dart';
import 'package:pilinarafuture/services/pip_overlay_service.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

class _FakePlayer extends Fake implements NativePlayer {
  @override
  final state = PlayerState();

  int pauseCount = 0;
  int disposeCount = 0;

  @override
  Future<void> pause({bool synchronized = true}) async {
    pauseCount++;
  }

  @override
  Future<void> dispose() async {
    disposeCount++;
  }

  @override
  Future<void> open(
    Playable playable, {
    bool play = true,
    bool synchronized = true,
  }) async {
    state.duration = const Duration(minutes: 10);
  }

  @override
  void setProperty(String property, String value) {}

  @override
  Future<void> seek(Duration position, {bool synchronized = true}) async {
    state.position = position;
  }

  @override
  late final stream = const PlayerStream(
    Stream.empty(),
    Stream.empty(),
    Stream.empty(),
    Stream.empty(),
    Stream.empty(),
    Stream.empty(),
    Stream.empty(),
    Stream.empty(),
    Stream.empty(),
    Stream.empty(),
    Stream.empty(),
    Stream.empty(),
    Stream.empty(),
    Stream.empty(),
    Stream.empty(),
  );
}

class _FakeDownloadLibraryService extends Fake
    implements DownloadLibraryService {
  int? lastUpdatedCid;
  int? lastUpdatedProgressMs;
  int? clearedCid;

  @override
  Future<void> updateLastLocalPlayed({
    required BiliDownloadEntryInfo entry,
    required int progressMs,
    required DownloadVideoPlayContext playContext,
  }) async {
    lastUpdatedCid = entry.cid;
    lastUpdatedProgressMs = progressMs;
  }

  @override
  Future<void> clearLastLocalPlayedIfCid(int cid) async {
    clearedCid = cid;
  }
}

class _FastCancelRestoreRoute extends StatefulWidget {
  final VideoDetailController sharedOwner;
  final VoidCallback onDisposed;

  const _FastCancelRestoreRoute({
    required this.sharedOwner,
    required this.onDisposed,
  });

  @override
  State<_FastCancelRestoreRoute> createState() =>
      _FastCancelRestoreRouteState();
}

class _FastCancelRestoreRouteState extends State<_FastCancelRestoreRoute> {
  late final VoidCallback _detach;

  @override
  void initState() {
    super.initState();
    _detach = widget.sharedOwner.retain();
  }

  @override
  void dispose() {
    if (PipOverlayService.isCurrentOwner(widget.sharedOwner)) {
      PipOverlayService.stopPip(MiniPlayerExit.cancelled);
    }
    _detach();
    widget.onDisposed();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class _TestIntroController extends CommonIntroController {
  _TestIntroController(super.videoDetailCtr);
  int onlineQueryCount = 0;
  int disposedCount = 0;

  @override
  bool get isShowOnlineTotal => true;

  @override
  (Object, int) get getFavRidType => (1, 2);

  @override
  int get copyright => 1;

  @override
  bool get hasEpisodes => false;

  @override
  StatDetail? getStat() => null;

  @override
  void queryVideoIntro() {}

  @override
  void actionLikeVideo() {}

  @override
  void actionShareVideo(BuildContext context) {}

  @override
  void actionTriple() {}

  @override
  void onChangeEpisode(BaseEpisodeItem episode) {}

  @override
  bool nextPlay({bool manual = false}) => false;

  @override
  bool prevPlay({bool manual = false}) => false;

  @override
  Future<void> queryOnlineTotal() async {
    if (disposed) return;
    onlineQueryCount++;
  }

  @override
  void disposeIntroResources() {
    disposedCount++;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory('.dart_tool').createTemp('pip-lifecycle-test-');
    Hive.init(tempDir.path);
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    localBoxes.video = await Hive.openBox('video', bytes: Uint8List(0));
    localBoxes.localCache = await Hive.openBox(
      'localCache',
      bytes: Uint8List(0),
    );
    localBoxes.watchProgress = await Hive.openBox<int>(
      'watchProgress',
      bytes: Uint8List(0),
    );
    await localBoxes.setting.put(SettingBoxKey.enableOnlineTotal, true);
    await localBoxes.setting.put(SettingBoxKey.showSeekPreview, false);
    biliHttp.api.interceptors
      ..clear()
      ..add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: const {'code': 0, 'data': <String, Object>{}},
            ),
          ),
        ),
      );
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
          'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
          (_) async =>
              const StandardMessageCodec().encodeMessage(<Object?>[null]),
        );
    // 初始化匿名账号的请求走上面的模拟拦截器，避免在首个组件测试内创建网络定时器。
    activeAccounts.heartbeat;
  });

  tearDownAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
          'dev.flutter.pigeon.wakelock_plus_platform_interface.WakelockPlusApi.toggle',
          null,
        );
    await networkSession.close();
    await Hive.close();
    await tempDir.delete(recursive: true);
  });

  tearDown(() {
    if (PipOverlayService.isInPipMode) {
      PipOverlayService.stopPip();
    }
    PipOverlayService.transition.reset();
    if (LivePipOverlayService.isInPipMode) {
      LivePipOverlayService.stopLivePip(callOnClose: false, immediate: true);
    }
    LivePipOverlayService.transition.reset();
    while (PlPlayerController.instanceExists()) {
      PlPlayerController.instance!.dispose();
    }
  });

  test('playback controls tolerate a missing player before setup and after disposal', () async {
    final controller = PlPlayerController.getInstance();
    expect(controller.videoPlayerController, isNull);
    expect(controller.isCompleted, isFalse);
    await controller.applyAuthorDefaultSpeed(42);
    await controller.onDoubleTapCenter();
    controller.dispose();
    expect(controller.isCompleted, isFalse);
    await controller.onDoubleTapCenter();
  });

  test(
    'unknown duration is not completion, but the last 50 ms still count',
    () {
      final native = _FakePlayer();
      final controller = PlPlayerController.forTesting(native);
      addTearDown(controller.dispose);
      expect(controller.isCompleted, isFalse);
      controller.updateDuration(const Duration(seconds: 1));
      native.state.position = const Duration(milliseconds: 949);
      expect(controller.isCompleted, isFalse);
      native.state.position = const Duration(milliseconds: 950);
      expect(controller.isCompleted, isTrue);
    },
  );

  Future<BuildContext> mountHost(WidgetTester tester) async {
    late BuildContext captured;
    await tester.pumpWidget(
      MaterialApp(
        builder: FlutterSmartDialog.init(),
        home: Builder(
          builder: (context) {
            captured = context;
            return const SizedBox.expand();
          },
        ),
      ),
    );
    return captured;
  }

  VideoDetailController makeVideo({
    PlPlayerController? player,
    String bvid = 'BV1test',
    int cid = 1,
    DownloadLibraryService? offline,
  }) => VideoDetailController(
    {
      'aid': cid,
      'bvid': bvid,
      'cid': cid,
      'videoType': VideoType.ugc,
      'heroTag': 'video-$cid',
    },
    player: player ?? PlPlayerController.forTesting(_FakePlayer()),
    offline: offline,
  )..start();

  void showWindow(
    BuildContext context,
    VideoDetailController video, {
    VoidCallback? restore,
  }) {
    PipOverlayService.startPip(
      context: context,
      plPlayerController: video.plPlayerController,
      controller: video,
      videoPlayerBuilder: (_, _, _) => const SizedBox.shrink(),
      onTapToReturn: restore ?? () {},
    );
  }

  _TestIntroController introOf(VideoDetailController video) =>
      video.bindIntro(() => _TestIntroController(video))
          as _TestIntroController;

  for (final exit in [MiniPlayerExit.closed, MiniPlayerExit.preempted]) {
    testWidgets(
      'a detached mini player stops counters and retires only on unmount ($exit)',
      (tester) async {
        final context = await mountHost(tester);
        final video = makeVideo();
        final detach = video.retain();
        final intro = introOf(video);
        expect(intro.timer?.isActive, isTrue);
        expect(intro.onlineQueryCount, 1);
        showWindow(context, video);
        expect(intro.timer, isNull);
        detach();
        await tester.pumpAndSettle();
        expect(intro.disposed, isFalse);
        expect(video.isEnteringPip, isTrue);
        intro.startTimer();
        expect(intro.timer?.isActive, isTrue);
        PipOverlayService.stopPip(exit);
        expect(video.isEnteringPip, isFalse);
        expect(intro.timer, isNull);
        expect(intro.disposed, isFalse);
        final requests = intro.onlineQueryCount;
        await tester.pump();
        expect(video.disposed, isTrue);
        expect(intro.disposedCount, 1);
        await tester.pump(const Duration(seconds: 11));
        expect(intro.onlineQueryCount, requests);
        detach();
        PipOverlayService.stopPip();
        expect(intro.disposedCount, 1);
      },
    );
  }

  testWidgets('a covered page keeps the session after the window closes', (
    tester,
  ) async {
    final context = await mountHost(tester);
    final video = makeVideo();
    final detach = video.retain();
    final intro = introOf(video);
    showWindow(context, video);
    await tester.pumpAndSettle();
    intro.startTimer();
    PipOverlayService.stopPip();
    expect(intro.timer, isNull);
    await tester.pump();
    expect(intro.disposedCount, 0);
    expect(video.disposed, isFalse);
    detach();
    expect(intro.disposedCount, 1);
    expect(video.disposed, isTrue);
  });

  test(
    'a late page release preserves chat and replies until the last owner exits',
    () {
      final video = makeVideo();
      final closeOld = video.retain();
      final intro = introOf(video);
      final discussion = video.bindDiscussion(DetailDiscussion(video));
      discussion.count.value = 43;
      final chat = video.bindChat(DetailChat(video));
      chat.hasVideoContext.value = true;

      final closeWindow = video.retain();
      final closeNew = video.retain();
      closeWindow();
      closeOld();
      expect(video.bindDiscussion(DetailDiscussion(video)), same(discussion));
      expect(discussion.count.value, 43);
      expect(discussion.disposed, isFalse);
      expect(video.bindChat(DetailChat(video)), same(chat));
      expect(chat.hasVideoContext.value, isTrue);
      expect(chat.disposed, isFalse);
      expect(intro.disposedCount, 0);

      closeNew();
      expect(video.disposed, isTrue);
      expect(discussion.disposed, isTrue);
      expect(chat.disposed, isTrue);
      expect(video.replies, isNull);
      expect(intro.disposedCount, 1);
    },
  );

  for (final overlapping in [false, true]) {
    testWidgets(
      'restore from a mini player with overlapping pages = $overlapping',
      (tester) async {
        final context = await mountHost(tester);
        final video = makeVideo();
        final oldPage = video.retain();
        final intro = introOf(video);
        showWindow(context, video);
        await tester.pumpAndSettle();
        if (!overlapping) oldPage();
        expect(PipOverlayService.matchingSource(video.args), same(video));
        expect(
          PipOverlayService.matchingSource({...video.args, 'cid': 42}),
          isNull,
        );
        video.cid.value = 42;
        expect(PipOverlayService.matchingSource(video.args), isNull);
        expect(
          PipOverlayService.matchingSource({...video.args, 'cid': '42'}),
          same(video),
        );
        final newPage = video.retain();
        PipOverlayService.stopPip(MiniPlayerExit.restored);
        expect(introOf(video), same(intro));
        intro.startTimer();
        await tester.pump();
        oldPage();
        expect(intro.disposed, isFalse);
        expect(video.disposed, isFalse);
        expect(intro.timer?.isActive, isTrue);
        expect(intro.onlineQueryCount, 2);
        await tester.pump(const Duration(seconds: 10));
        expect(intro.onlineQueryCount, 3);
        newPage();
        expect(intro.disposedCount, 1);
        expect(intro.timer, isNull);
        expect(video.retain, throwsStateError);
      },
    );
  }

  testWidgets(
    'cancelling restore and removing an underlying page release exactly one player',
    (tester) async {
      final context = await mountHost(tester);
      final video = makeVideo(player: PlPlayerController.getInstance());
      final page = video.retain();
      showWindow(context, video);
      await tester.pumpAndSettle();
      expect(PipOverlayService.transition.beginRestore(), isTrue);
      var routeDisposed = false;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _FastCancelRestoreRoute(
            sharedOwner: video,
            onDisposed: () => routeDisposed = true,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(PipOverlayService.isInPipMode, isTrue);
      Navigator.of(context).pop();
      await tester.pumpAndSettle();
      expect(routeDisposed, isTrue);
      expect(PipOverlayService.transition.phase, PipPhase.hidden);
      expect(PlPlayerController.instanceExists(), isTrue);
      expect(video.disposed, isFalse);
      page();
      expect(PlPlayerController.instanceExists(), isFalse);

      final detached = makeVideo(player: PlPlayerController.getInstance());
      final release = detached.retain();
      showWindow(context, detached);
      release();
      expect(PlPlayerController.instanceExists(), isTrue);
      PipOverlayService.stopPip();
      await tester.pump();
      expect(PlPlayerController.instanceExists(), isFalse);
    },
  );

  testWidgets(
    'preempting offline Pop Shrink PiP captures latest player position and persists local progress',
    (tester) async {
      final context = await mountHost(tester);
      final fakeLibrary = _FakeDownloadLibraryService();

      final fakeNative = _FakePlayer();
      final offlinePlayer = PlPlayerController.forTesting(fakeNative);
      final entry = BiliDownloadEntryInfo(
        isCompleted: true,
        totalBytes: 1000,
        downloadedBytes: 1000,
        title: 'Offline Test',
        typeTag: '80',
        cover: '',
        preferedVideoQuality: 80,
        guessedTotalBytes: 1000,
        totalTimeMilli: 600000,
        danmakuCount: 0,
        avid: 100,
        bvid: 'BV1offline',
        pageData: PageInfo(
          cid: 1001,
          page: 1,
          part: 'P1',
          hasAlias: false,
          tid: 0,
        ),
      );

      final videoCtr =
          makeVideo(
              bvid: 'BV1offline',
              cid: 1001,
              player: offlinePlayer,
              offline: fakeLibrary,
            )
            ..isFileSource = true
            ..entry = entry
            ..playedTime = const Duration(seconds: 10);
      final page = videoCtr.retain();

      await offlinePlayer.setDataSource(
        FileSource(
          dir: tempDir.path,
          typeTag: '80',
          isMp4: true,
          hasDashAudio: false,
        ),
        bvid: 'BV1offline',
        cid: 1001,
        autoplay: false,
      );
      // 模拟在小窗中继续播放到了 75 秒（原页面 positionListener 已移除，playedTime 仍停在 10 秒）
      fakeNative.state.position = const Duration(seconds: 75);

      showWindow(context, videoCtr);
      await tester.pumpAndSettle();
      page();
      expect(videoCtr.disposed, isFalse);
      PipOverlayService.stopPip(MiniPlayerExit.preempted);

      expect(videoCtr.playedTime, const Duration(seconds: 75));
      expect(localBoxes.watchProgress.get('1001'), 75000);
      expect(fakeLibrary.lastUpdatedCid, 1001);
      expect(fakeLibrary.lastUpdatedProgressMs, 75000);

      await tester.pump();
    },
  );

  testWidgets(
    'a live source remains untouched when a video closes and late cleanup cannot pause a new owner',
    (tester) async {
      final context = await mountHost(tester);
      final native = _FakePlayer();
      final player = PlPlayerController.forTesting(native, playerCount: 2);
      final video = makeVideo(player: player, bvid: 'BV1race', cid: 2002);
      final release = video.retain();
      await player.setDataSource(
        NetworkSource(videoSource: 'test://video', audioSource: null),
        bvid: 'BV1race',
        cid: 2002,
        autoplay: false,
      );
      showWindow(context, video);
      await tester.pumpAndSettle();
      player.isLive = true;
      PipOverlayService.stopPip(MiniPlayerExit.preempted);
      await tester.pump();
      expect(native.pauseCount, 0);
      player.isLive = false;
      showWindow(context, video);
      await tester.pumpAndSettle();
      release();
      PipOverlayService.stopPip(MiniPlayerExit.preempted);
      expect(native.pauseCount, 1);
      player.isLive = true;
      await tester.pump(const Duration(milliseconds: 350));
      expect(native.pauseCount, 1);
      expect(native.disposeCount, 0);
      player.dispose();
      expect(native.disposeCount, 1);
    },
  );

  test(
    'a second session cannot revoke callbacks after returning to the first',
    () {
      final player = PlPlayerController.forTesting(
        _FakePlayer(),
        playerCount: 3,
      );
      final a = makeVideo(player: player);
      final close1 = a.retain();
      final callback = player.onNeedsPlayerInit;
      expect(callback, isNotNull);
      final overlay = a.retain();
      close1();
      expect(player.onNeedsPlayerInit, same(callback));
      final close2 = a.retain();
      overlay();
      final b = makeVideo(player: player, cid: 2);
      expect(player.onNeedsPlayerInit, isNot(same(callback)));
      a.bindNeedsPlayerInit();
      b.dispose();
      expect(player.onNeedsPlayerInit, same(callback));
      final c = makeVideo(player: player, cid: 3);
      final delayed = c.retain();
      a.bindNeedsPlayerInit();
      delayed();
      expect(player.onNeedsPlayerInit, same(callback));
      close2();
      expect(player.onNeedsPlayerInit, isNull);
    },
  );

  testWidgets(
    'PipTransitionCoordinator.reset invokes pending onCompleted when restore is interrupted before animation finishes',
    (tester) async {
      final coordinator = PipTransitionCoordinator();
      int completedCount = 0;

      coordinator
        ..beginEnter(sourceRect: const Rect.fromLTWH(0, 0, 300, 170))
        ..markEnterDone();
      expect(coordinator.beginRestore(), isTrue);

      coordinator.attachRestorePage(
        targetRect: const Rect.fromLTWH(0, 0, 300, 170),
        onCompleted: () => completedCount++,
      );
      // 动画尚未完成，此时被外部抢占调用 reset()
      expect(completedCount, 0);
      coordinator.reset();

      expect(coordinator.phase, PipPhase.hidden);
      expect(completedCount, 1);

      // 再次 reset 不得重复回调
      coordinator.reset();
      expect(completedCount, 1);
    },
  );

  testWidgets(
    'old overlay removal cannot close or hijack a replacement in the same frame',
    (tester) async {
      final context = await mountHost(tester);
      final old = makeVideo();
      final next = makeVideo(cid: 2);
      var taps = 0;
      showWindow(context, old, restore: () => fail('stale restore'));
      await tester.pumpAndSettle();
      final previous = tester.widget<PipWindow>(find.byType(PipWindow));
      PipOverlayService.stopPip(MiniPlayerExit.preempted);
      showWindow(context, next, restore: () => taps++);
      previous.onClose();
      previous.onTapToReturn();
      await tester.pumpAndSettle();
      expect(old.disposed, isTrue);
      expect(next.disposed, isFalse);
      expect(PipOverlayService.isCurrentOwner(next), isTrue);
      expect(taps, 0);
      PipOverlayService.onTapToReturn();
      PipOverlayService.onTapToReturn();
      expect(taps, 1);
      PipOverlayService.stopPip();
      await tester.pump();
      expect(next.disposed, isTrue);
    },
  );

  testWidgets(
    'overlay loses its host before insertion and releases the session',
    (tester) async {
      final context = await mountHost(tester);
      final video = makeVideo();
      showWindow(context, video);
      await tester.pumpWidget(const SizedBox());
      expect(PipOverlayService.isInPipMode, isFalse);
      expect(video.disposed, isTrue);
    },
  );

  testWidgets(
    'preemption pauses the covered session while loading and releases the decoder only on the last exit',
    (tester) async {
      final context = await mountHost(tester);
      final native = _FakePlayer();
      final player = PlPlayerController.forTesting(native, playerCount: 2);
      await player.setDataSource(
        NetworkSource(
          videoSource: 'https://test.invalid/a.mp4',
          audioSource: null,
        ),
        bvid: 'BV1multi',
        cid: 5001,
        autoplay: false,
      );
      VideoDetailController start() =>
          makeVideo(player: player, bvid: 'BV1multi', cid: 5001);
      final first = start();
      showWindow(context, first);
      await tester.pumpAndSettle();
      PipOverlayService.stopPip(MiniPlayerExit.preempted);
      await tester.pump();
      expect(first.disposed, isTrue);
      expect(native.disposeCount, 0);
      expect(native.pauseCount, 1);
      final second = start();
      final page = second.retain();
      player.dataStatus.value = DataStatus.loading;
      showWindow(context, second);
      await tester.pumpAndSettle();
      PipOverlayService.stopPip(MiniPlayerExit.preempted);
      await tester.pump();
      expect(native.pauseCount, 2);
      expect(native.disposeCount, 0);
      player.dataStatus.value = DataStatus.loaded;
      showWindow(context, second);
      page();
      await tester.pumpAndSettle();
      PipOverlayService.stopPip(MiniPlayerExit.preempted);
      await tester.pump();
      expect(native.disposeCount, 1);
      expect(native.pauseCount, 3);
    },
  );

  testWidgets(
    'LivePipOverlayService tracks fromPop and releases refcount cleanly on preemption',
    (tester) async {
      final context = await mountHost(tester);
      final livePlayer = PlPlayerController.getInstance(isLive: true);
      final ownerToken = Object();

      LivePipOverlayService.startLivePip(
        context: context,
        heroTag: 'live-pop-tag',
        roomId: 12345,
        plPlayerController: livePlayer,
        controller: ownerToken,
        fromPop: true,
      );
      await tester.pump();

      expect(LivePipOverlayService.isInPipMode, isTrue);
      expect(LivePipOverlayService.isFromPop, isTrue);
      expect(LivePipOverlayService.isCurrentOwner(ownerToken), isTrue);

      // 模拟 VideoDetailPageV 抢占 Pop 收起直播小窗：消费 fromPop 并释放 +1 引用计数
      final liveFromPop = LivePipOverlayService.consumeFromPop();
      expect(liveFromPop, isTrue);
      expect(LivePipOverlayService.isFromPop, isFalse);

      LivePipOverlayService.stopLivePip(callOnClose: false, immediate: true);
      livePlayer.dispose();
      await tester.pump();

      // 单例引用计数归零，不会残留泄漏污染后续视频小窗
      expect(PlPlayerController.instanceExists(), isFalse);
      expect(LivePipOverlayService.isInPipMode, isFalse);
    },
  );

  for (final detached in [false, true]) {
    for (final restore in [false, true]) {
      testWidgets(
        'a live room handoff releases the owner once (detached=$detached, restore=$restore)',
        (tester) async {
          final context = await mountHost(tester);
          final player = PlPlayerController.getInstance(isLive: true);
          final owner = Object();
          final released = <bool>[];
          var closed = 0;
          LivePipOverlayService.startLivePip(
            context: context,
            heroTag: 'live',
            roomId: 1,
            plPlayerController: player,
            controller: owner,
            fromPop: detached,
            releaseRoom: released.add,
            onClose: () => closed++,
          );
          await tester.pump();
          final transferred = LivePipOverlayService.handoff(
            restoringRoom: restore,
          );
          expect(transferred, restore && detached);
          expect(
            LivePipOverlayService.handoff(restoringRoom: restore),
            isFalse,
          );
          expect(released, [detached]);
          expect(closed, 0);
          expect(LivePipOverlayService.isCurrentOwner(owner), isFalse);
          expect(PlPlayerController.instanceExists(), restore || !detached);
          if (restore) {
            final next = PlPlayerController.getInstance(isLive: true);
            expect(next, same(player));
            if (transferred) PlPlayerController.updatePlayCount();
            next.dispose();
          }
          if (!detached) player.dispose();
          await tester.pump();
          expect(PlPlayerController.instanceExists(), isFalse);
        },
      );
    }
  }
}
