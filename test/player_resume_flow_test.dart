import 'dart:async';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/accounts/application/selection.dart';
import 'package:pilinarafuture/features/segments/application/policy.dart';
import 'package:pilinarafuture/features/segments/presentation/skip_controls.dart';
import 'package:pilinarafuture/http/api.dart';
import 'package:pilinarafuture/http/client.dart';
import 'package:pilinarafuture/http/endpoint.dart';
import 'package:pilinarafuture/http/sponsor_block_api.dart';
import 'package:pilinarafuture/models/common/account_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_model.dart';
import 'package:pilinarafuture/models/common/sponsor_block/segment_type.dart';
import 'package:pilinarafuture/models/common/sponsor_block/skip_type.dart';
import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/models_new/history/history.dart';
import 'package:pilinarafuture/models_new/history/list.dart';
import 'package:pilinarafuture/models_new/sponsor_block/segment_item.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/data.dart';
import 'package:pilinarafuture/pages/video/controller.dart';
import 'package:pilinarafuture/pages/video/introduction/ugc/controller.dart';
import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/playback/progress.dart';
import 'package:pilinarafuture/playback/resume.dart';
import 'package:pilinarafuture/playback/source.dart';
import 'package:pilinarafuture/playback/status.dart';
import 'package:pilinarafuture/plugin/pl_player/controller.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/player.dart'
    show DecoderDetails;
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:pilinarafuture/utils/accounts/account.dart';
import 'package:pilinarafuture/utils/storage_key.dart';

class _PartPage extends VideoDetailController {
  _PartPage() : super({}) {
    cid = signal(1);
  }

  @override
  void onAddItem(Object item) => listData.add(item);
}

class _PartIntro extends UgcIntroController {
  _PartIntro(super.videoDetailCtr) {
    videoDetail.value.pages = [Part(cid: 1), Part(cid: 2)];
  }

  final changes = <(int?, Duration?)>[];

  @override
  Future<bool> onChangeEpisode(
    BaseEpisodeItem episode, {
    bool isStein = false,
    bool manual = false,
    Duration? seekTo,
  }) async {
    changes.add((episode.cid, seekTo));
    return true;
  }
}

class _VideoAccount extends Fake implements LoginAccount {
  @override
  int get mid => 1;
  @override
  bool get isLogin => true;
}

class _Player extends Fake implements NativePlayer {
  @override
  final state = PlayerState();
  @override
  final current = <Media>[];
  final positions = StreamController<Duration>.broadcast(sync: true);
  final opened = Completer<void>();
  Completer<void>? openGate;
  final opens = <String>[];
  Stream<String> errors = const Stream.empty();
  Completer<void>? playGate;
  Completer<void>? pauseGate;
  final rates = <double, Completer<void>>{};

  @override
  Future<void> play({bool synchronized = true}) async {
    state.playing = true;
    await playGate?.future;
  }

  @override
  Future<void> pause({bool synchronized = true}) async {
    state.playing = false;
    await pauseGate?.future;
  }

  @override
  Future<void> setRate(double rate, {bool synchronized = true}) async {
    state.rate = rate;
    await rates[rate]?.future;
  }

  final properties = <String>[];
  @override
  bool disposed = false;
  Stream<Duration> durations = const Stream.empty();
  final seeks = <Duration>[];

  @override
  late final stream = PlayerStream(
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
    positions.stream,
    durations,
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
    const Stream.empty(),
    errors,
  );

  @override
  Future<void> open(
    Playable playable, {
    bool play = true,
    bool synchronized = true,
  }) async {
    current
      ..clear()
      ..add(playable as Media);
    opens.add(current.single.uri);
    state.position = Duration.zero;
    state.duration = const Duration(hours: 2);
    if (!opened.isCompleted) opened.complete();
    await openGate?.future;
  }

  @override
  String getProperty(String property) {
    properties.add(property);
    return property == 'cache-speed' ? '800' : '';
  }

  @override
  void setProperty(String property, String value) {}

  @override
  Future<void> seek(Duration position, {bool synchronized = true}) async {
    // 与依赖一致：seek 完成不代表原生位置已更新。
    seeks.add(position);
  }

  void emit(Duration position) {
    state.position = position;
    positions.add(position);
  }
}

class _BlockController with SegmentPlaybackMixin {
  _BlockController(this.controller, this.resume, this.player);
  final pending = <Completer<LoadingState<List<SegmentItemModel>>>>[];
  @override
  Future<LoadingState<List<SegmentItemModel>>> fetchSegments(
    String bvid,
    int cid,
  ) {
    final gate = Completer<LoadingState<List<SegmentItemModel>>>();
    pending.add(gate);
    return gate.future;
  }

  final PlPlayerController controller;
  final PlaybackResume resume;
  @override
  final _Player player;
  @override
  SegmentPolicy get blockConfig => controller.blockConfig;
  @override
  bool get canAutoSkip => !controller.processing && !resume.hasUserTarget;
  @override
  bool get autoPlay => false;
  @override
  bool get preInitPlayer => true;
  @override
  bool get isUgc => true;
  @override
  int get timeLength => 7200000;
  @override
  int get currPosInMilliseconds => player.state.position.inMilliseconds;
  @override
  Future<void> seekTo(Duration duration, {bool userInitiated = true}) =>
      controller.seekTo(duration, userInitiated: userInitiated);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const history = Duration(seconds: 3347);
  final reportedProgress = <int>[];
  final requestedPaths = <String>[];
  Completer<Map<String, Object>>? playInfoResponse;
  Completer<void>? playInfoRequested;
  const playUrlData = {
    'quality': 64,
    'timelength': 7200000,
    'last_play_time': 900000,
    'last_play_cid': 1,
    'accept_quality': [64],
    'support_formats': [
      {
        'quality': 64,
        'codecs': ['avc1'],
      },
    ],
    'dash': {
      'video': [
        {
          'id': 64,
          'baseUrl': 'https://test.invalid/video',
          'codecs': 'avc1',
          'width': 1280,
          'height': 720,
        },
      ],
    },
  };

  setUpAll(() async {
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
          onRequest: (options, handler) async {
            requestedPaths.add(options.path);
            if (options.path == Api.heartBeat) {
              reportedProgress.add((options.data as Map)['played_time'] as int);
            }
            Object data = const {'b_3': 'test', 'b_4': 'test'};
            if (options.path == Api.playInfo) {
              if (playInfoRequested?.isCompleted == false) {
                playInfoRequested!.complete();
              }
              data = await playInfoResponse!.future;
            } else if (VideoType.values.any(
              (type) => type.api == options.path,
            )) {
              data = options.path == VideoType.ugc.api
                  ? playUrlData
                  : const {
                      'video_info': playUrlData,
                      'watch_progress': {'current_watch_progress': 900000},
                    };
            }
            handler.resolve(
              Response(
                requestOptions: options,
                statusCode: 200,
                data:
                    options.uri.pathSegments.last ==
                        SponsorBlockApi.skipSegments
                    ? const <Map<String, dynamic>>[]
                    : {'code': 0, 'data': data},
              ),
            );
          },
        ),
      );
  });
  setUp(() {
    reportedProgress.clear();
    requestedPaths.clear();
    playInfoResponse = Completer<Map<String, Object>>();
    playInfoRequested = Completer<void>();
  });
  tearDownAll(() async {
    await networkSession.close();
    await Hive.close();
  });

  group('跨分 P 续播', () {
    final info = PlayInfoData.fromJson({
      'last_play_cid': 2,
      'last_play_time': 12345,
    });

    tearDown(() async {
      await localBoxes.setting.deleteAll([
        SettingBoxKey.autoResumePart,
        SettingBoxKey.continuePlayingPart,
      ]);
    });

    test('默认只跳转一次并保留毫秒进度', () async {
      final page = _PartPage();
      final intro = _PartIntro(page);
      expect(await page.resumeLastPart(intro, info), isTrue);
      expect(await page.resumeLastPart(intro, info), isFalse);
      expect(intro.changes, [(2, const Duration(milliseconds: 12345))]);
      expect(page.listData, isEmpty);
    });

    test('关闭自动跳转时仅提示，关闭总开关时不提示也不跳转', () async {
      await localBoxes.setting.put(SettingBoxKey.autoResumePart, false);
      final page = _PartPage();
      final intro = _PartIntro(page);
      await page.resumeLastPart(intro, info);
      expect(page.listData, [1]);
      expect(intro.changes, isEmpty);
      await localBoxes.setting.put(SettingBoxKey.continuePlayingPart, false);
      await localBoxes.setting.put(SettingBoxKey.autoResumePart, true);
      final disabled = _PartPage();
      final other = _PartIntro(disabled);
      await disabled.resumeLastPart(other, info);
      expect(disabled.listData, isEmpty);
      expect(other.changes, isEmpty);
    });

    test('忽略当前分 P、无效或已移除的分 P', () async {
      for (final cid in [null, 0, 1, 3]) {
        final page = _PartPage();
        final intro = _PartIntro(page);
        await page.resumeLastPart(
          intro,
          PlayInfoData.fromJson({'last_play_cid': cid}),
        );
        expect(intro.changes, isEmpty);
        expect(page.listData, isEmpty);
      }
    });
  });

  Future<void> mount(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      builder: FlutterSmartDialog.init(),
      home: const Scaffold(body: SizedBox()),
    ),
  );

  Future<void> open(PlPlayerController controller, PlaybackResume resume) =>
      controller.setDataSource(
        NetworkSource(videoSource: 'test://video', audioSource: null),
        playbackResume: resume,
        seekTo: resume.pendingTarget,
        autoplay: false,
        bvid: 'BV1test',
        cid: 1,
      );

  testWidgets('直播连接断开后明确暂停，自动重试不能重启；手动刷新仍可播放', (tester) async {
    await mount(tester);
    final failures = StreamController<String>.broadcast(sync: true);
    final decoder = _Player()..errors = failures.stream;
    final controller = PlPlayerController.forTesting(decoder);
    expect(
      await controller.setDataSource(
        NetworkSource(
          videoSource: 'https://test.invalid/live',
          audioSource: null,
        ),
        isLive: true,
      ),
      isTrue,
    );
    failures.add('tcp: ffurl_read returned 0');
    await controller.pause();
    await tester.pump(const Duration(seconds: 3));
    expect(decoder.opens.length, 1);
    await controller.refreshPlayer();
    expect(decoder.opens.length, 2);
    failures
      ..add('Failed to open https://test.invalid/live')
      ..add('tcp: ffurl_read returned 0');
    await tester.pump(const Duration(seconds: 3));
    expect(decoder.opens.length, 3);
    failures.add('tcp: ffurl_read returned 0');
    await open(controller, PlaybackResume());
    await tester.pump(const Duration(seconds: 3));
    expect(decoder.opens.length, 4);
    expect(decoder.opens.last, 'test://video');
    await failures.close();
    await decoder.positions.close();
  });

  testWidgets('备用线路按最后播放位置恢复，暂停时不消耗下一个候选地址', (tester) async {
    await mount(tester);
    final failures = StreamController<String>.broadcast(sync: true);
    final decoder = _Player()..errors = failures.stream;
    final controller = PlPlayerController.forTesting(decoder);
    final urls = [
      'https://first.invalid/video',
      'https://two.invalid/video',
      'https://three.invalid/video',
    ];
    await controller.setDataSource(
      NetworkSource(
        videoSource: urls.first,
        audioSource: null,
        backups: [for (final url in urls.skip(1)) (video: url, audio: null)],
      ),
      bvid: 'BV1test',
      cid: 8,
    );
    controller.isBuffering.value = true;
    decoder.state.position = const Duration(seconds: 16);
    Future<void> disconnect() async {
      failures.add('tcp: ffurl_read returned 0');
      await tester.pump(const Duration(seconds: 1));
    }

    await disconnect();
    expect(decoder.opens, urls.take(2));
    expect(decoder.current.single.start, const Duration(seconds: 16));
    await controller.pause();
    await disconnect();
    expect(decoder.opens, urls.take(2));
    await controller.play(hideControls: false);
    await disconnect();
    expect(decoder.opens, urls);
    await failures.close();
    await decoder.positions.close();
  });

  testWidgets('快速换集只打开首尾两个源，旧回调不启动后续请求', (tester) async {
    await mount(tester);
    final decoder = _Player()..openGate = Completer<void>();
    final controller = PlPlayerController.forTesting(decoder);
    final ready = <int>[];
    Future<void> load(int part) => controller.setDataSource(
      NetworkSource(videoSource: 'test://video/$part', audioSource: null),
      bvid: 'BV1test',
      cid: part,
      autoplay: false,
      onInit: () => ready.add(part),
    );
    final first = load(1);
    await decoder.opened.future;
    final second = load(2);
    final last = load(3);
    await controller.seekTo(const Duration(seconds: 11));
    await tester.pump();
    final pending = [...decoder.opens];
    decoder.openGate!.complete();
    await Future.wait([first, second, last]);
    expect(pending, ['test://video/1']);
    expect(decoder.opens, ['test://video/1', 'test://video/3']);
    expect(ready, [3]);
    expect(controller.processing, isFalse);
    expect(controller.cid, 3);
    expect(decoder.current.single.start, const Duration(seconds: 11));
    await decoder.positions.close();
  });

  test(
    'a desktop restore cannot revive a manually paused or replaced decoder',
    () async {
      final decoder = _Player();
      final controller = PlPlayerController.forTesting(decoder);
      expect(await controller.pauseTemporarily(), isNull);
      await controller.play(hideControls: false);
      final permit = await controller.pauseTemporarily();
      expect(permit!(), isTrue);
      await controller.pause();
      expect(permit(), isFalse);
      await controller.play(hideControls: false);
      final previous = await controller.pauseTemporarily();
      await open(controller, PlaybackResume());
      expect(previous!(), isFalse);
      await decoder.positions.close();
    },
  );

  test('同一解码器上迟到的播放、暂停和倍速回调不能覆盖较新操作', () async {
    final decoder = _Player()..playGate = Completer<void>();
    final controller = PlPlayerController.forTesting(decoder);
    final playing = controller.play(hideControls: false);
    await controller.pause();
    decoder.playGate!.complete();
    await playing;
    expect(controller.playerStatus.isPaused, isTrue);
    decoder.pauseGate = Completer<void>();
    final pausing = controller.pause();
    await controller.play(hideControls: false);
    decoder.pauseGate!.complete();
    await pausing;
    expect(controller.playerStatus.isPlaying, isTrue);
    decoder.rates[2.0] = Completer<void>();
    final faster = controller.setPlaybackSpeed(2);
    await controller.setPlaybackSpeed(1.5);
    decoder.rates[2.0]!.complete();
    await faster;
    expect(controller.playbackSpeed, 1.5);
    await decoder.positions.close();
  });

  VideoDetailController videoPage(VideoType type, {int? progress}) {
    activeAccounts.apply({AccountType.video: _VideoAccount()}, hasLogin: true);
    final page = VideoDetailController({'progress': ?progress})
      ..bvid = 'BV1test'
      ..aid = 1
      ..cid = signal(1)
      ..heroTag = 'history-test'
      ..videoType = type
      ..isFileSource = false
      ..isVertical = signal(false);
    PlPlayerController.setPlayCallBack(
      () => null,
      playOwner: page.bindPlaylist((
        next: () {},
        previous: () {},
        hasEpisodes: () => false,
      )),
    );
    return page;
  }

  for (final type in VideoType.values) {
    for (final entry in {53: 53000, 0: 0, -1: 0}.entries) {
      test(
        'history $type progress ${entry.key} has priority over both accounts',
        () async {
          final progress = HistoryItemModel(
            history: History(cid: 1),
            progress: entry.key,
          ).playbackProgress;
          expect(progress, entry.value);
          final page = videoPage(type, progress: progress);
          await page.queryVideoUrl(reinitializePlayer: false);
          // 历史入口不等待额外进度查询，显式 0 也不能被当作缺省值。
          expect(playInfoResponse!.isCompleted, isFalse);
          expect(page.defaultST, Duration(milliseconds: entry.value));
          playInfoResponse!.complete({
            'last_play_time': 3347000,
            'last_play_cid': 1,
          });
          await page.queryVideoUrl(fromReset: true, reinitializePlayer: false);
          expect(page.defaultST, Duration(milliseconds: entry.value));
          expect(
            requestedPaths.where((path) => path == Api.playInfo),
            hasLength(1),
          );
        },
      );
    }
  }

  test('Shorts forwards playback and loop events until detached', () {
    final player = _Player();
    final positions = <Duration>[];
    final playing = <bool>[];
    final dm = PlPlayerController.forShorts(player, 42, history)
      ..addPositionListener(positions.add)
      ..addStatusListener((status) => playing.add(status.isPlaying))
      ..syncShortsPlaying(true)
      ..syncShortsPosition(history)
      ..syncShortsPosition(Duration.zero)
      ..syncShortsPlaying(false)
      ..syncDanmakuSpeed(2);
    expect(dm.cid, 42);
    expect(dm.duration.value, history.inSeconds);
    expect(dm.playbackSpeed, 2);
    dm
      ..detachShorts()
      ..syncShortsPlaying(true)
      ..syncShortsPosition(history);
    expect(positions, [history, Duration.zero]);
    expect(playing, [true, false]);
    expect(dm.videoPlayerController, isNull);
  });

  test('returning to the same page cannot revive a previous URL query or block the next one', () async {
    final page = videoPage(VideoType.ugc);
    final owner = PlPlayerController.playOwner!;
    final old = page.queryVideoUrl(reinitializePlayer: false);
    await playInfoRequested!.future;
    expect(page.isQuerying, isTrue);
    final current = page.guardSource();
    void activate(MediaOwner who) =>
        PlPlayerController.setPlayCallBack(() => null, playOwner: who);
    activate(owner);
    expect(current(), isTrue);
    activate(MediaOwner.video(owner.tag));
    activate(owner);
    expect(current(), isFalse);
    expect(page.ownsPlayback, isTrue);
    expect(page.isQuerying, isFalse);
    playInfoResponse!.complete({'last_play_time': 3347000, 'last_play_cid': 1});
    await old;
    expect(page.defaultST, isNull);
    await page.queryVideoUrl(reinitializePlayer: false);
    expect(page.defaultST, history);
    expect(
      requestedPaths.where((path) => path == VideoType.ugc.api),
      hasLength(2),
    );
    expect(page.isQuerying, isFalse);
    page.releaseMedia();
  });

  test('ordinary entry requests both APIs in parallel and uses the recording progress', () async {
    final page = videoPage(VideoType.ugc);
    final query = page.queryVideoUrl(reinitializePlayer: false);
    await playInfoRequested!.future;
    // HTTP 拦截器在 playInfo 尚未返回时已收到播放地址请求。
    await Future<void>.delayed(Duration.zero);
    expect(requestedPaths, contains(VideoType.ugc.api));
    playInfoResponse!.complete({'last_play_time': 3347000, 'last_play_cid': 1});
    await query;
    expect(page.defaultST, history);
  });

  test('decoder properties wait for output and stop after disposal', () {
    final player = _Player();
    expect(player.propertyWhenReady('hwdec-current'), isNull);
    player.state.duration = const Duration(hours: 1);
    expect(player.propertyWhenReady('cache-speed'), isNull);
    expect(player.properties, isEmpty);
    player.state
      ..width = 480
      ..height = 360;
    expect(player.propertyWhenReady('cache-speed'), '800');
    player.state
      ..width = 0
      ..height = 0
      ..audioParams = const AudioParams(sampleRate: 48000);
    expect(player.propertyWhenReady('cache-speed'), '800');
    player.disposed = true;
    expect(player.propertyWhenReady('hwdec-current'), isNull);
    expect(player.properties, ['cache-speed', 'cache-speed']);
  });

  testWidgets(
    'a reset cannot seek the next source, a paused timeline at zero can',
    (tester) async {
      await mount(tester);
      final durations = StreamController<Duration>.broadcast(sync: true);
      final player = _Player()..durations = durations.stream;
      final controller = PlPlayerController.forTesting(player);
      await open(controller, PlaybackResume());
      player.emit(const Duration(seconds: 9));
      await open(controller, PlaybackResume());
      player.state.duration = Duration.zero;
      player.emit(Duration.zero);
      await controller.seekTo(const Duration(seconds: 17));
      await controller.seekTo(const Duration(seconds: 21));
      expect(player.seeks, isEmpty);
      // An event queued for the first source cannot acknowledge the new one.
      player.positions.add(const Duration(seconds: 9));
      expect(player.seeks, isEmpty);
      durations.add(player.state.duration = const Duration(minutes: 10));
      expect(player.seeks, [const Duration(seconds: 21)]);
      player.emit(const Duration(seconds: 21));
      await controller.seekTo(Duration.zero);
      expect(player.seeks, [const Duration(seconds: 21), Duration.zero]);
      expect(player.properties, isNot(contains('time-pos')));
      await durations.close();
      await player.positions.close();
    },
  );

  testWidgets('a seek during source recovery runs once after the new open', (
    tester,
  ) async {
    await mount(tester);
    final player = _Player();
    final controller = PlPlayerController.forTesting(player);
    await open(controller, PlaybackResume());
    player
      ..emit(const Duration(seconds: 9))
      ..openGate = Completer<void>();
    final loading = controller.refreshPlayer();
    await tester.pump();
    expect(player.opens, hasLength(2));
    await controller.seekTo(const Duration(seconds: 17));
    player.emit(const Duration(seconds: 1));
    expect(player.seeks, isEmpty);
    await controller.seekTo(const Duration(seconds: 20));
    player.openGate!.complete();
    await loading;
    expect(player.seeks, [const Duration(seconds: 20)]);
    player.emit(const Duration(seconds: 20));
    expect(player.seeks, hasLength(1));
    await player.positions.close();
  });

  testWidgets(
    'last user choice waits for native loading and wins over Media.start',
    (tester) async {
      await mount(tester);
      final player = _Player();
      final controller = PlPlayerController.forTesting(player);
      final resume = PlaybackResume(history);
      await open(controller, resume);
      expect(controller.dataStatus.value, DataStatus.loaded);
      expect(player.current.single.start, history);
      await controller.seekTo(const Duration(seconds: 20));
      await controller.seekTo(Duration.zero);
      expect(player.seeks, isEmpty);
      expect(resume.pendingTarget, Duration.zero);
      controller.enableHeart = true;
      expect(
        controller.savePageProgress(
          video: const ProgressVideo(bvid: 'BV1test', cid: 1),
          resume: resume,
          position: const Duration(seconds: 6),
        ),
        isNull,
      );
      player.emit(history);
      expect(player.seeks, [Duration.zero]);
      expect(resume.pendingTarget, Duration.zero);
      player
        ..emit(Duration.zero)
        ..emit(const Duration(seconds: 2));
      expect(resume.pendingTarget, isNull);
      await tester.runAsync(() async {
        await controller.savePageProgress(
          video: const ProgressVideo(bvid: 'BV1test', cid: 1),
          resume: resume,
          position: const Duration(seconds: 2),
        );
      });
      expect(reportedProgress, [2]);
      expect(find.text('已跳转至上次观看位置'), findsNothing);
      await player.positions.close();
    },
  );

  testWidgets(
    'initialization keeps the manual target and reapplies it after open',
    (tester) async {
      await mount(tester);
      final player = _Player()..openGate = Completer<void>();
      final controller = PlPlayerController.forTesting(player);
      final resume = PlaybackResume(history);
      final opening = open(controller, resume);
      await player.opened.future;
      await controller.seekTo(Duration.zero);
      player.emit(history);
      expect(player.seeks, isEmpty);
      player.openGate!.complete();
      await opening;
      expect(player.seeks, [Duration.zero]);
      player.emit(Duration.zero);
      expect(resume.pendingTarget, isNull);
      await player.positions.close();
    },
  );

  testWidgets(
    'restarting after recovery at 53 seconds can report two seconds on exit',
    (tester) async {
      await mount(tester);
      const target = Duration(seconds: 53);
      final player = _Player();
      final controller = PlPlayerController.forTesting(player);
      final resume = PlaybackResume(target);
      await open(controller, resume);
      player.emit(target);
      expect(resume.pendingTarget, isNull);
      await controller.seekTo(Duration.zero);
      expect(player.seeks, [Duration.zero]);
      player
        ..emit(Duration.zero)
        ..emit(const Duration(seconds: 2));
      controller.enableHeart = true;
      await tester.runAsync(() async {
        await controller.savePageProgress(
          video: const ProgressVideo(bvid: 'BV1test', cid: 1),
          resume: resume,
          position: const Duration(seconds: 2),
        );
      });
      expect(reportedProgress, [2]);
      await player.positions.close();
      unawaited(SmartDialog.dismiss<void>(status: SmartStatus.allToast));
      await tester.pumpAndSettle();
    },
  );

  testWidgets(
    'position reached during initialization is confirmed before automatic skip',
    (tester) async {
      await mount(tester);
      final player = _Player()..openGate = Completer<void>();
      final controller = PlPlayerController.forTesting(player);
      final resume = PlaybackResume(history);
      final block = _BlockController(controller, resume, player);
      block.segmentList.add(
        SegmentModel(
          uuid: 'test',
          segmentType: SegmentType.sponsor,
          segment: (3347000, 3360000),
          skipType: SkipType.alwaysSkip,
        ),
      );
      block.initSkip();
      final opening = open(controller, resume);
      await player.opened.future;
      player.emit(history);
      expect(resume.pendingTarget, history);
      expect(player.seeks, isEmpty);
      player.openGate!.complete();
      await opening;
      expect(resume.pendingTarget, isNull);
      player.emit(history);
      expect(player.seeks, [const Duration(seconds: 3360)]);
      block.cancelBlockListener();
      await player.positions.close();
      unawaited(SmartDialog.dismiss<void>(status: SmartStatus.allToast));
      await tester.pumpAndSettle();
    },
  );

  test('an old part cannot append segments, repeated votes do not duplicate progress marks', () async {
    final player = _Player();
    final block = _BlockController(
      PlPlayerController.forTesting(player),
      PlaybackResume(history),
      player,
    );
    addTearDown(player.positions.close);
    addTearDown(block.resetBlock);
    SegmentItemModel row(String id, int start) => SegmentItemModel(
      uuid: id,
      category: 'sponsor',
      segment: [start, start + 5000],
      videoDuration: 60000,
    );
    final old = block.querySponsorBlock(bvid: 'b', cid: 12);
    final latest = block.querySponsorBlock(bvid: 'b', cid: 13);
    block.pending.last.complete(Success([row('new', 8000)]));
    await latest;
    block.pending.first.complete(Success([row('old', 9000)]));
    await old;
    expect(block.segmentList.map((item) => item.uuid), ['new']);
    await block.handleSBData([
      row('new', 8000),
      row('extra', 20000),
      row('extra', 20000),
    ]);
    expect(block.segmentProgressList.length, 2);
    expect(block.segmentList.map((item) => item.uuid), ['new', 'extra']);
    await block.handleSBData([row('', 16000), row('', 32000)]);
    expect(block.segmentList.length, 4);
    expect(block.segmentProgressList.length, 4);
    final abandoned = block.querySponsorBlock(bvid: 'b', cid: 12);
    block
      ..closeSegments()
      ..closeSegments();
    block.pending.last.complete(Success([row('late', 9000)]));
    await abandoned;
    await block.querySponsorBlock(bvid: 'b', cid: 14);
    expect(block.pending, hasLength(3));
    expect(block.segmentList, isEmpty);
    expect(block.segmentProgressList, isEmpty);
  });

  testWidgets(
    'SponsorBlock detail button replaces the pending history with user target',
    (tester) async {
      await mount(tester);
      final player = _Player();
      final controller = PlPlayerController.forTesting(player);
      final resume = PlaybackResume(history);
      final block = _BlockController(controller, resume, player);
      await open(controller, resume);
      block.segmentList.add(
        SegmentModel(
          uuid: 'test',
          segmentType: SegmentType.sponsor,
          segment: (10000, 20000),
          skipType: SkipType.skipManually,
        ),
      );
      block.showSBDetail(tester.element(find.byType(Scaffold)));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('跳过此片段'));
      await tester.pumpAndSettle();
      expect(resume.pendingTarget, const Duration(seconds: 20));
      expect(resume.hasUserTarget, isTrue);
      player.emit(history);
      expect(player.seeks, [const Duration(seconds: 20)]);
      player.emit(const Duration(seconds: 20));
      expect(resume.pendingTarget, isNull);
      await player.positions.close();
    },
  );
}
