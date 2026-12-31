import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import 'package:pilinarafuture/grpc/bilibili/app/listener/v1.pb.dart'
    show PlaylistSource;
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/models/common/video/base_quality.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models/video/play/url.dart';
import 'package:pilinarafuture/pages/audio/controller.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/models/data_source.dart';
import 'package:pilinarafuture/router/navigation.dart';
import 'package:pilinarafuture/routes/_session/audio/input.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

class _FakePlayer extends Fake implements NativePlayer {
  @override
  final state = PlayerState();
  final openedMedia = <Media>[];
  final seeks = <Duration>[];
  final positions = StreamController<Duration>.broadcast(sync: true);
  final durations = StreamController<Duration>.broadcast(sync: true);
  final playings = StreamController<bool>.broadcast(sync: true);
  final bufferings = StreamController<bool>.broadcast(sync: true);
  final completeds = StreamController<bool>.broadcast(sync: true);
  Duration? nativePosition;

  @override
  late final stream = PlayerStream(
    const Stream.empty(),
    playings.stream,
    completeds.stream,
    positions.stream,
    durations.stream,
    bufferings.stream,
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
  );

  @override
  Future<void> open(
    Playable playable, {
    bool play = true,
    bool synchronized = true,
  }) async {
    openedMedia.add(playable as Media);
    state.duration = const Duration(minutes: 10);
    state.position = Duration.zero;
    nativePosition = Duration.zero;
  }

  @override
  String getProperty(String property) => property == 'time-pos'
      ? nativePosition == null
            ? ''
            : '${nativePosition!.inMilliseconds / 1000}'
      : '';

  @override
  void setProperty(String property, String value) {}

  @override
  Future<void> seek(Duration position, {bool synchronized = true}) async {
    seeks.add(position);
    nativePosition = state.position = position;
  }

  @override
  Future<void> dispose() async {
    await positions.close();
    await durations.close();
    await playings.close();
    await bufferings.close();
    await completeds.close();
  }

  void emitPosition(Duration position) {
    nativePosition = state.position = position;
    positions.add(position);
  }

  void emitCompleted(bool completed) {
    state.completed = completed;
    completeds.add(completed);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    nav = AppNavigation(builder: (_) => const SizedBox())..observers = [];
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    localBoxes.video = await Hive.openBox('video', bytes: Uint8List(0));
    localBoxes.localCache = await Hive.openBox(
      'localCache',
      bytes: Uint8List(0),
    );
    await localBoxes.setting.put(SettingBoxKey.showSeekPreview, false);
    biliHttp.api.interceptors
      ..clear()
      ..add(
        InterceptorsWrapper(
          onRequest: (options, handler) => handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: const {
                'code': 0,
                'data': {'b_3': 'test', 'b_4': 'test'},
              },
            ),
          ),
        ),
      );
  });

  tearDownAll(() async {
    await networkSession.close();
    await Hive.close();
  });

  tearDown(() {
    nav.home();
    Get.reset();
  });

  VideoDetailController makeVideoController({
    required PlPlayerController plPlayerController,
    required String heroTag,
    bool autoPlay = true,
  }) {
    final controller = VideoDetailController({})
      ..bvid = 'BV1audioSync'
      ..aid = 12345
      ..cid = signal(67890)
      ..heroTag = heroTag
      ..videoType = VideoType.ugc
      ..isPlayAll = false
      ..isFileSource = false
      ..isVertical = signal(false)
      ..minVideoHeight = 360
      ..maxVideoHeight = 720
      ..plPlayerController = plPlayerController
      ..autoPlay = autoPlay
      ..videoUrl = 'https://test.invalid/video'
      ..audioUrl = 'https://test.invalid/audio'
      ..data = PlayUrlModel(timeLength: 600000)
      ..firstVideo = VideoItem(
        id: 64,
        quality: VideoQuality.high720,
        width: 1280,
        height: 720,
      );
    PlPlayerController.setPlayCallBack(
      () => null,
      playOwner: controller.bindPlaylist((
        next: () {},
        previous: () {},
        hasEpisodes: () => false,
      )),
    );
    return controller;
  }

  Future<void> mountApp(WidgetTester tester) async {
    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: '/',
        getPages: [
          GetPage(
            name: '/',
            page: () => const Scaffold(body: SizedBox()),
          ),
          GetPage(
            name: '/audio',
            page: () => const Scaffold(body: SizedBox()),
          ),
        ],
      ),
    );
  }

  testWidgets(
    'syncs position from audio seek, stream ticks, and completion; rejects late ticks after consume',
    (tester) async {
      await mountApp(tester);
      final player = _FakePlayer();
      final plController = PlPlayerController.forTesting(player);
      const heroTag = 'video-audio-sync-1';
      final videoController =
          makeVideoController(
              plPlayerController: plController,
              heroTag: heroTag,
            )
            ..playedTime = const Duration(seconds: 15)
            // 未进入听视频页时，忽略同步写入
            ..syncPositionFromAudio(const Duration(seconds: 99));
      expect(videoController.playedTime, const Duration(seconds: 15));
      expect(videoController.consumePendingAudioSyncPosition(), isNull);

      videoController.toAudioPage();
      await tester.pumpAndSettle();
      final route = (nav.build(
        tester.element(find.byType(Scaffold)),
      ) as Navigator).pages.last;
      expect(route.name, RouteId.audio.legacy);
      final args = route.arguments! as AudioRequest;
      expect(args.heroTag, heroTag);
      expect(args.from, PlaylistSource.UP_ARCHIVE);
      expect(args.start, const Duration(seconds: 15));

      final audioPlayer = _FakePlayer()
        ..state.duration = const Duration(minutes: 10);
      final audioController = AudioController(args)
        ..attachForTesting(
          testPlayer: audioPlayer,
          videoDetailController: videoController,
        );

      // completed=false 不得将进度误写为视频总时长
      audioPlayer.emitCompleted(false);
      expect(videoController.playedTime, const Duration(seconds: 15));

      // 模拟拖动进度条后立即 seek 并退出（position.value 已在拖动中置为 125，
      // 不依赖后续秒级 position tick）
      audioController
        ..position.value = 125
        ..isDragging = false;
      await audioController.onSeek(const Duration(seconds: 125));
      expect(audioPlayer.seeks, [const Duration(seconds: 125)]);
      expect(videoController.playedTime, const Duration(seconds: 125));

      // 正常播放位置推进也会同步
      audioPlayer.emitPosition(const Duration(seconds: 130));
      expect(videoController.playedTime, const Duration(seconds: 130));

      // 播完时同步到总时长
      audioPlayer.emitCompleted(true);
      expect(videoController.playedTime, const Duration(minutes: 10));

      // 返回视频页消费待同步进度后，退场动画期间的迟到 tick 不得污染后续状态
      final synced = videoController.consumePendingAudioSyncPosition();
      expect(synced, const Duration(minutes: 10));
      expect(videoController.consumePendingAudioSyncPosition(), isNull);

      audioPlayer.emitPosition(const Duration(seconds: 131));
      expect(videoController.playedTime, const Duration(minutes: 10));
      expect(videoController.consumePendingAudioSyncPosition(), isNull);

      audioController.onClose();
      await player.dispose();
    },
  );

  testWidgets(
    'autoPlay=false does not accept audio progress writeback and onReset clears pending sync',
    (tester) async {
      await mountApp(tester);
      final player = _FakePlayer();
      final plController = PlPlayerController.forTesting(player);

      final pausedController = makeVideoController(
        plPlayerController: plController,
        heroTag: 'video-no-autoplay',
        autoPlay: false,
      )..toAudioPage();
      await tester.pump();
      pausedController.syncPositionFromAudio(const Duration(seconds: 40));
      expect(pausedController.playedTime, isNull);
      expect(pausedController.consumePendingAudioSyncPosition(), isNull);

      nav.home();
      await tester.pumpAndSettle();

      final activeController =
          makeVideoController(
              plPlayerController: plController,
              heroTag: 'video-reset-test',
              autoPlay: true,
            )
            ..playedTime = const Duration(seconds: 10)
            ..toAudioPage();
      await tester.pump();
      activeController
        ..syncPositionFromAudio(const Duration(seconds: 80))
        ..onReset();
      expect(activeController.playedTime, isNull);
      expect(activeController.consumePendingAudioSyncPosition(), isNull);

      await player.dispose();
    },
  );

  testWidgets(
    'audio sync seeks existing PlPlayerController directly without re-opening media',
    (tester) async {
      await mountApp(tester);
      final player = _FakePlayer();
      final plController = PlPlayerController.forTesting(player);
      await plController.setDataSource(
        NetworkSource(
          videoSource: 'https://test.invalid/video',
          audioSource: null,
        ),
        autoplay: false,
        bvid: 'BV1audioSync',
        cid: 67890,
        duration: const Duration(minutes: 10),
      );
      plController.playerStatus = PlayerStatus.completed;
      player.nativePosition = const Duration(minutes: 10);
      player.seeks.clear();

      const heroTag = 'video-seek-existing';
      final videoController =
          makeVideoController(
              plPlayerController: plController,
              heroTag: heroTag,
            )
            ..playedTime = const Duration(minutes: 10)
            ..toAudioPage();
      await tester.pumpAndSettle();

      const target = Duration(minutes: 2, seconds: 5);
      videoController.syncPositionFromAudio(target);
      final audioSyncPos = videoController.consumePendingAudioSyncPosition();
      expect(audioSyncPos, target);

      plController.position.value = audioSyncPos!.inSeconds;
      if (plController.playerStatus.isCompleted &&
          plController.durationInMilliseconds > 0 &&
          plController.durationInMilliseconds - audioSyncPos.inMilliseconds >
              1000) {
        plController.playerStatus = PlayerStatus.paused;
      }
      await plController.seekTo(audioSyncPos, userInitiated: true);

      expect(player.openedMedia, hasLength(1));
      expect(player.seeks, [target]);
      expect(plController.position.value, target.inSeconds);
      expect(plController.playerStatus, PlayerStatus.paused);

      await player.dispose();
    },
  );
}
