import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/shorts/application/playback.dart';
import 'package:pilinarafuture/models/shorts_video.dart';
import 'package:pilinarafuture/models_new/video/video_detail/data.dart';
import 'package:pilinarafuture/playback/session.dart';
import 'package:pilinarafuture/playback/tracks.dart';

const _video = ShortsVideo(
  bvid: 'BV17x411w7KC',
  aid: 170001,
  cid: 1,
  title: 'item',
  cover: '',
  duration: 30,
);
const _tracks = (video: 'fake', audio: 'separate');

final class _Driver {
  final stages = <ClipStage>[];
  final rejects = <ClipRejection>[];
  final released = <int>[];
  final requested = <ClipMedia>[];
  final arrived = <VideoDetailData?>[];
  var fallback = 0;
  int calls = 0;
  ReadClipIntro intro = (_, _) async => null;
  ReadClipTracks tv = (_, _, _) async => _tracks;
  Future<int?> Function(ClipMedia, SourceLoad)? open;
  Future<void> Function(int)? release;

  late final session = ClipPlayback<int>(
    video: _video,
    intro: (video, token) => intro(video, token),
    tv: (video, cid, token) => tv(video, cid, token),
    dash: (_, _, _) async {
      fallback++;
      return _tracks;
    },
    open: (media, load) async {
      requested.add(media);
      calls++;
      return open != null ? await open!(media, load) : calls;
    },
    release: (i) async {
      released.add(i);
      await release?.call(i);
    },
    onStage: stages.add,
    onDetail: arrived.add,
    onReject: rejects.add,
  );
}

void main() {
  test('a substituted intro can never replace the active video, even on a quick return', () async {
    final run = _Driver();
    final pending = Completer<VideoDetailData?>();
    late CancelToken first;
    run.intro = (_, token) {
      first = token;
      return pending.future;
    };
    final old = run.session.activate();
    expect(run.session.activate(), same(old));
    run.session.pause();
    expect(first.isCancelled, isTrue);
    run.intro = (_, _) async => null;
    await run.session.activate();
    expect(run.session.output, 1);
    pending.complete(null);
    await old;
    expect(run.arrived, hasLength(1));
    expect(run.stages, [
      ClipStage.details,
      ClipStage.details,
      ClipStage.stream,
      ClipStage.playing,
    ]);
    run.session.dispose();
    expect(run.released, [1]);
  });
  test('no fallback network call after deactivation, genuine missing TV stream falls back', () async {
    final run = _Driver();
    final pending = Completer<MediaTracks?>();
    final sent = Completer<CancelToken>();
    run.tv = (_, _, token) {
      sent.complete(token);
      return pending.future;
    };
    final old = run.session.activate();
    final token = await sent.future;
    run.session.pause();
    pending.complete(null);
    await old;
    expect(token.isCancelled, isTrue);
    expect(run.fallback, 0);
    run.tv = (_, _, _) async => null;
    await run.session.activate();
    expect(run.fallback, 1);
    expect(run.requested.single, (
      cid: 1,
      duration: const Duration(seconds: 30),
      tracks: _tracks,
    ));
    expect(run.rejects, isEmpty);
    run.session.dispose();
  });
  test('in-flight output is released once before a successor opens, stale callbacks cannot publish', () async {
    final run = _Driver();
    final first = Completer<SourceLoad>();
    final gate = Completer<int?>();
    final close = Completer<void>();
    final closing = Completer<void>();
    run
      ..open = (_, load) {
        first.complete(load);
        return gate.future;
      }
      ..release = (_) async {
        closing.complete();
        await close.future;
      };
    final old = run.session.activate();
    final load = await first.future;
    run.session.pause();
    expect(load.current, isFalse);
    run.open = null;
    final next = run.session.activate();
    gate.complete(1);
    await closing.future;
    expect(run.session.output, isNull);
    expect(run.calls, 1);
    close.complete();
    await Future.wait([old, next]);
    expect(run.session.output, 2);
    expect(run.stages.where((e) => e == ClipStage.playing), hasLength(1));
    expect(run.released, [1]);
    run.release = null;
    run.session
      ..pause()
      ..dispose();
    expect(run.released, [1, 2]);
  });
  test('failed native opens are retryable, closing is final', () async {
    final run = _Driver()..open = (_, _) async => throw StateError('render');
    await run.session.activate();
    expect(run.stages.last, ClipStage.failed);
    expect(run.session.output, isNull);
    run.open = null;
    await run.session.activate();
    expect(run.session.output, 2);
    run.session.dispose();
    await run.session.activate();
    expect(run.released, [2]);
    expect(run.session.output, isNull);
    expect(run.calls, 2);
  });
}
