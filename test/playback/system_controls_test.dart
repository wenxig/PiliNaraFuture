import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/models_new/pgc/pgc_info_model/episode.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/models_new/video/video_detail/page.dart';
import 'package:pilinarafuture/playback/metadata.dart';
import 'package:pilinarafuture/playback/ownership.dart';
import 'package:pilinarafuture/playback/system_controls.dart';

void main() {
  late List<String> events;
  late SystemControls controls;
  late MediaOwner video;
  late MediaOwner live;
  late bool episodes;
  PlaybackTransport commands(String source, [Completer<void>? stop]) =>
      PlaybackTransport(
        play: () async => events.add('play $source'),
        pause: () async => events.add('pause $source'),
        seek: (time) async => events.add('seek $source ${time.inMilliseconds}'),
        isPlaying: () => false,
        interrupt: () => null,
        stop: () => stop?.future,
      );

  PlaylistControls playlist(String source) => (
    hasEpisodes: () => episodes,
    next: () => events.add('next $source'),
    previous: () => events.add('previous $source'),
  );

  MediaTrack item(MediaOwner owner, String name) => (
    owner: owner,
    item: MediaItem(id: 'same-id', title: name),
  );

  void progress(MediaOwner owner, [int ms = 100]) => controls.update(
    owner,
    .playing,
    false,
    owner.room != null,
    position: Duration(milliseconds: ms),
    speed: 1.5,
  );

  setUp(() {
    events = [];
    episodes = false;
    video = MediaOwner.video('video', playlist: playlist('video'));
    live = MediaOwner.live(
      'live',
      controls: (
        toggleDanmaku: () => events.add('toggle'),
        refresh: () async => events.add('refresh'),
      ),
    );
    controls = SystemControls(
      ActiveMedia(commands('video')),
      enableBackgroundPlay: true,
      updatePip: (live, playing) => events.add('pip $live $playing'),
    );
  });

  test(
    'only the current owner can dispatch, update or withdraw a notification',
    () async {
      final other = MediaOwner.video(video.tag, playlist: playlist('other'));
      controls
        ..publish(item(video, 'first'))
        ..activate(video);
      expect(controls.mediaItem.value?.title, 'first');
      controls
        ..activate(other)
        ..publish(item(other, 'second'));
      progress(other, 987);
      controls.publish(item(video, 'late'));
      progress(video);
      expect(controls.release(video), isFalse);
      expect(controls.mediaItem.value?.title, 'second');
      expect(controls.playbackState.value.updatePosition.inMilliseconds, 987);
      await controls.skipToPrevious();
      expect(events, ['pip false true', 'previous other']);
      expect(controls.release(other), isTrue);
      expect(controls.mediaItem.value, isNull);
      expect(
        controls.playbackState.value.processingState,
        AudioProcessingState.idle,
      );
      await controls.skipToNext();
      expect(events, hasLength(2));
    },
  );

  test('metadata and progress may arrive in either order. The latest item follows its owner', () {
    controls.activate(video);
    progress(video);
    expect(events, isEmpty);
    controls.publish(item(video, 'first'));
    expect(events, ['pip false true']);
    expect(controls.playbackState.value.androidCompactActionIndices, [0, 1, 2]);
    for (var i = 0; i < 100; i++) {
      progress(video);
    }
    expect(events, hasLength(1));
    progress(video, 110);
    expect(events, hasLength(2));
    episodes = true;
    progress(video, 110);
    expect(events, hasLength(3));
    expect(controls.playbackState.value.androidCompactActionIndices, [1, 2, 3]);
    expect(
      controls.playbackState.value.systemActions,
      contains(MediaAction.skipToNext),
    );
    controls
      ..activate(live)
      ..publish(item(live, 'room'));
    progress(live);
    expect(
      controls.playbackState.value.systemActions,
      isNot(contains(MediaAction.skipToNext)),
    );
    controls.activate(video);
    expect(controls.playbackState.value.playing, isFalse);
    expect(controls.mediaItem.value?.title, 'first');
  });

  test(
    'room controls are isolated from the playlist and from listen mode',
    () async {
      controls.activate(video);
      await controls.customAction('ACTION_DM');
      await controls.skipToNext();
      controls.activate(live);
      await controls.skipToPrevious();
      await controls.customAction('ACTION_DM');
      await controls.customAction('ACTION_REFRESH');
      final audio = MediaOwner.audio(
        video.tag,
        transport: commands('audio'),
        controls: playlist('audio'),
      );
      controls.activate(audio);
      await controls.customAction('ACTION_REFRESH');
      await controls.play();
      await controls.seek(const Duration(milliseconds: 321));
      await controls.skipToPrevious();
      await controls.pause();
      controls.activate(video);
      expect(controls.release(audio), isFalse);
      await controls.play();
      expect(events, [
        'next video',
        'toggle',
        'refresh',
        'play audio',
        'seek audio 321',
        'previous audio',
        'pause audio',
        'play video',
      ]);
    },
  );

  test(
    'a previous narration finishing its stop cannot idle a newer room',
    () async {
      final end = Completer<void>();
      final book = MediaOwner.audio(
        'article',
        transport: commands('book', end),
        controls: playlist('book'),
      );
      controls.activate(book);
      final stop = controls.stop();
      controls
        ..activate(live)
        ..publish(item(live, 'live'));
      progress(live);
      end.complete();
      await stop;
      expect(controls.playbackState.value.playing, isTrue);
      expect(
        controls.playbackState.value.processingState,
        AudioProcessingState.ready,
      );
    },
  );

  test('background toggle clears and restores the current track only', () {
    controls
      ..activate(video)
      ..publish(item(video, 'video'));
    progress(video);
    controls.enableBackgroundPlay = false;
    expect(controls.mediaItem.value, isNull);
    controls.publish(item(video, 'newer'));
    progress(video, 555);
    expect(controls.mediaItem.value, isNull);
    controls.enableBackgroundPlay = true;
    expect(controls.mediaItem.value?.title, 'newer');
    expect(controls.playbackState.value.updatePosition.inMilliseconds, 555);
  });

  test('units, labels and part selection follow the media kind', () {
    final data = VideoDetailData(title: 'video', duration: 40);
    expect(
      video.videoTrack(data, 4).item.duration,
      const Duration(seconds: 40),
    );
    data.pages = [
      Part(cid: 2, part: 'other'),
      Part(cid: 4, part: 'part', duration: 25),
    ];
    final current = video.videoTrack(data, 4).item;
    expect(current.title, 'part');
    expect(current.duration, const Duration(seconds: 25));
    final course = EpisodeItem(from: 'pugv', duration: 15, longTitle: 'lesson');
    final episode = EpisodeItem(duration: 15000, title: 'episode');
    final a = video.episodeTrack(course, 2, 'course').item;
    final b = video.episodeTrack(episode, 3, 'show').item;
    expect(
      (a.title, a.artist, a.duration),
      ('lesson', 'course', const Duration(seconds: 15)),
    );
    expect((b.title, b.artist, b.duration), ('episode', 'show', a.duration));
  });
}
