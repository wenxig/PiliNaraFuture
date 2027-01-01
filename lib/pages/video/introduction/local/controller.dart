import 'dart:async' show unawaited;

import 'package:flutter/scheduler.dart' show SchedulerBinding;

import 'package:pilinarafuture/features/video/domain/episode_path.dart';
import 'package:pilinarafuture/features/video/presentation/episode_offsets.dart';
import 'package:pilinarafuture/models/common/video/play_repeat.dart';
import 'package:pilinarafuture/models_new/download/bili_download_entry_info.dart';
import 'package:pilinarafuture/models_new/download/download_playback.dart';
import 'package:pilinarafuture/models_new/video/video_detail/episode.dart';
import 'package:pilinarafuture/models_new/video/video_detail/stat_detail.dart';
import 'package:pilinarafuture/pages/common/common_intro_controller.dart';
import 'package:pilinarafuture/platform/environment.dart';
import 'package:pilinarafuture/playback/media_system.dart';
import 'package:pilinarafuture/playback/metadata.dart';
import 'package:pilinarafuture/services/download/download_library_service.dart';
import 'package:pilinarafuture/state/signals.dart';

class LocalIntroController extends CommonIntroController {
  LocalIntroController(super.videoDetailCtr);

  @override
  void queryVideoIntro() {}

  @override
  int get copyright => throw UnimplementedError();

  @override
  void actionLikeVideo() {}

  @override
  void actionShareVideo(context) {}

  @override
  void actionTriple() {}

  @override
  (Object, int)? get getFavRidType => null;

  @override
  StatDetail? getStat() => null;

  @override
  bool get isShowOnlineTotal => false;

  @override
  void onChangeEpisode(BaseEpisodeItem episode) => throw UnimplementedError();

  late final Set<String> aidSet = {};

  @override
  bool get hasEpisodes => list.length > 1;

  @override
  void initialize() {
    super.initialize();
    videoDetail.value.title = videoDetailCtr.args['title'];
    unawaited(
      _initPlaylist(
        videoDetailCtr.offline,
        DownloadVideoPlayContext.fromArguments(videoDetailCtr.args),
      ),
    );
  }

  /// 播放列表直接取缓存库的分组结果：带合集上下文时只放该合集，否则放全部
  /// 缓存；顺序都是 合集 → 视频/分P 页 → 分P序号，且只含已缓存完成的条目。
  Future<void> _initPlaylist(
    DownloadLibraryService libraryService,
    DownloadVideoPlayContext? playContext,
  ) async {
    await libraryService.waitForInitialization;
    if (disposed) {
      return;
    }
    final list = libraryService.resolvePlaylist(playContext);
    this.list.value = list;
    final currCid = videoDetailCtr.cid.value;
    final index = list.indexWhere((e) => e.cid == currCid);
    this.index.value = index == -1 ? 0 : index;
    if (list.isNotEmpty && PlatformUtils.isMobile) {
      onVideoDetailChange(list[this.index.value]);
    }
    if (this.index.value != 0) {
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (disposed ||
            index != this.index.value ||
            currCid != videoDetailCtr.cid.value) {
          return;
        }
        final state = videoDetailCtr.scrollKey.currentState;
        if (state != null && state.mounted) {
          final nested = state.innerNestedPositions.firstOrNull;
          if (nested != null && nested.hasContentDimensions) {
            nested.localJumpTo(EpisodeLayout.fixed(index, nested));
          }
        } else {
          final position =
              videoDetailCtr.introScrollCtr?.positions.singleOrNull;
          if (position != null && position.hasContentDimensions) {
            position.jumpTo(EpisodeLayout.fixed(index, position));
          }
        }
      });
    }
  }

  final index = signal(-1);
  final list = ListSignal<BiliDownloadEntryInfo>([]);

  @override
  bool prevPlay({bool manual = false}) => _move(forward: false, manual: manual);

  @override
  bool nextPlay({bool manual = false}) => _move(forward: true, manual: manual);

  bool _move({required bool forward, required bool manual}) {
    if (disposed) return false;
    final player = videoDetailCtr.plPlayerController;
    final next = adjacentIndex(
      index.peek(),
      list.length,
      forward: forward,
      cycle: forward && player.playRepeat == PlayRepeat.listCycle,
    );
    if (next == null) return false;
    if (next == index.peek()) {
      player.play(repeat: true, userInitiated: manual);
    } else {
      if (manual) player.markManualEpisodeChange();
      playIndex(next);
    }
    return true;
  }

  void playIndex(
    int index, {
    BiliDownloadEntryInfo? entry,
  }) {
    entry ??= list[index];
    videoDetailCtr
      ..onReset()
      ..cover.value = entry.cover
      ..aid = entry.avid
      ..bvid = entry.bvid
      ..cid.value = entry.cid
      ..args['dirPath'] = entry.entryDirPath
      ..initFileSource(entry)
      ..initPlayerIfNeeded(false);
    videoDetail
      ..value.title = entry.showTitle
      ..notifyMutation();
    this.index.value = index;
    if (PlatformUtils.isMobile) {
      onVideoDetailChange(entry);
    }
  }

  void onVideoDetailChange(BiliDownloadEntryInfo entry) {
    mediaSystem?.controls.publish(mediaOwner.offlineTrack(entry));
  }
}
