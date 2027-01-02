import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/models/common/video/video_type.dart';
import 'package:pilinarafuture/playback/progress.dart';
import 'package:pilinarafuture/playback/resume.dart';

void main() {
  const film = ProgressVideo(
    cid: 11,
    bvid: 'BV1show',
    episode: 2,
    season: 8,
    subtype: 1,
    type: VideoType.pgc,
  );
  const clip = ProgressVideo(cid: 12, bvid: 'BV1clip');
  final sent = <(ProgressVideo, int)>[];
  late PlaybackProgress progress;
  setUp(() {
    sent.clear();
    progress = PlaybackProgress((target, value) async {
      sent.add((target, value));
    });
  });
  test(
    'position and state share a clock that resets on seek and source change',
    () {
      progress
        ..bind(clip)
        ..tick(1)
        ..tick(4)
        ..tick(5)
        ..tick(6, event: .status)
        ..tick(7, event: .status)
        ..anchor(const Duration(seconds: 100))
        ..tick(101)
        ..tick(107)
        ..anchor(const Duration(seconds: 10))
        ..tick(15)
        ..bind(film)
        ..tick(5)
        ..tick(5, event: .finished);
      expect(sent, [
        (clip, 5),
        (clip, 7),
        (clip, 107),
        (clip, 15),
        (film, 5),
        (film, -1),
      ]);
    },
  );
  test('an old page flush cannot inherit the episode metadata or advance a new playback clock', () async {
    progress
      ..bind(film)
      ..tick(5);
    await progress.flush(
      video: clip,
      resume: PlaybackResume(),
      position: const Duration(seconds: 99),
    );
    progress.tick(10);
    expect(sent, [(film, 5), (clip, 99), (film, 10)]);
    expect(sent[1].$1.episode, isNull);
    expect(sent[1].$1.season, isNull);
  });
  test('an unconfirmed target protects periodic events, completion and manual flush', () async {
    final resume = PlaybackResume(const Duration(seconds: 53));
    progress
      ..bind(clip, resume: resume)
      ..tick(7)
      ..tick(10, event: .status)
      ..tick(12, event: .finished);
    await progress.flush(
      video: clip,
      resume: resume,
      position: const Duration(seconds: 6),
      durationMs: 6000,
    );
    expect(sent, isEmpty);
    resume.confirm(const Duration(seconds: 53));
    await progress.flush(
      video: clip,
      resume: resume,
      position: const Duration(seconds: 53),
      durationMs: 53999,
    );
    expect(sent, [(clip, -1)]);
  });
  test('unknown duration is not completion, and empty or missing identities cannot be uploaded', () async {
    progress
      ..bind(null)
      ..tick(10)
      ..bind(const ProgressVideo(cid: 65))
      ..tick(10)
      ..bind(const ProgressVideo(cid: 5, bvid: '', type: VideoType.pugv))
      ..tick(14);
    await progress.flush(
      video: clip,
      resume: PlaybackResume(),
      position: Duration.zero,
      durationMs: 500,
    );
    await progress.flush(
      video: clip,
      resume: PlaybackResume(),
      position: const Duration(seconds: 1),
      durationMs: 0,
    );
    const course = ProgressVideo(cid: 11, aid: 12, type: VideoType.pugv);
    progress
      ..bind(course)
      ..tick(5);
    expect(sent, [(clip, 1), (course, 5)]);
  });
}
