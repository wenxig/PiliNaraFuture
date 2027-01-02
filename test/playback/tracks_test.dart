import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/playback/tracks.dart';
import 'package:pilinarafuture/plugin/pl_player/platform/media.dart';

void main() {
  const primary = (
    video: 'https://v.example/test',
    audio: 'https://a.example/one',
  );
  test(
    'EDL expresses byte counts even with Unicode and delimiter characters',
    () {
      const pair = (video: '中;🚆', audio: '音,轨');
      expect(pair.resolve(web: false), (
        uri: 'edl://!no_chapters;%8%中;🚆;!new_stream;!no_chapters;%7%音,轨',
        transport: pair.video,
        webAudio: null,
      ));
      final ascii = primary.resolve(web: false);
      expect(
        ascii.uri,
        'edl://!no_chapters;%22%https://v.example/test;!new_stream;!no_chapters;%21%https://a.example/one',
      );
      expect(ascii.transport, primary.video);
    },
  );
  test('web separates audio, audio-only routes through its own address, and empty tracks play the combined file', () {
    expect(primary.resolve(web: true), (
      uri: primary.video,
      transport: primary.video,
      webAudio: primary.audio,
    ));
    for (final web in [true, false]) {
      expect(primary.resolve(web: web, audioOnly: true), (
        uri: primary.audio,
        transport: primary.audio,
        webAudio: null,
      ));
      for (final track in [null, '']) {
        expect((video: 'av', audio: track).resolve(web: web, audioOnly: true), (
          uri: 'av',
          transport: 'av',
          webAudio: null,
        ));
      }
    }
  });
  test('multipart clips keep order, skip absent durations and include fractional seconds', () {
    final segments = concatenateParts([
      (url: 'A;片', milliseconds: 1234),
      (url: 'B', milliseconds: null),
      (url: 'C', milliseconds: 0),
    ]);
    expect(segments, 'edl://!no_chapters;%5%A;片,length=1.234;%1%B;%1%C;');
    expect(utf8.encode('A;片').length, 5);
  });
  test('backup variants prefer matching hosts, then try distinct audio-only changes', () {
    const a = 'https://v.example/other';
    const b = 'https://b.example/v';
    const c = 'https://b.example/a';
    const d = 'https://d.example/v';
    expect(primary.backups([primary.video, b, b, '', d], [a, c, c, '']), [
      (video: primary.video, audio: a),
      (video: b, audio: c),
      (video: d, audio: primary.audio),
      (video: primary.video, audio: c),
    ]);
    expect(primary.backups([primary.video], [primary.audio]), isEmpty);
  });
  test('a retry keeps rotation and position but drops the previous proxy and web audio option', () {
    const options = {
      'video-rotate': '90',
      'http-proxy': 'http://old.test',
      'audio': 'old',
    };
    final media = playbackMedia(
      (video: 'file:///video', audio: null),
      options: options,
      start: const Duration(seconds: 11),
    );
    expect(media.extras, {'video-rotate': '90'});
    expect(media.start, const Duration(seconds: 11));
    expect(options.length, 3);
  });
}
