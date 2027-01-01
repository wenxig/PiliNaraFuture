import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/subtitle_files.dart';
import 'package:pilinarafuture/domain/subtitles.dart';
import 'package:pilinarafuture/features/subtitles/application/library.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/subtitle.dart';

void main() {
  final srt = utf8.encode(
    '\ufeff1\r\n00:00:02,030 --> 00:01:01,001\r\n长段\r\n下一行\r\n\r\n2\r\n00:00:01,059 --> 00:00:03,000\r\n开场\r\n',
  );
  const vtt =
      'WEBVTT\n\n00:00:01.059 --> 00:00:03.000\n开场\n\n00:00:02.030 --> 00:01:01.001\n长段\n下一行';
  const ass = r'''[Events]
Format: Layer, Start, End, Style, Name, MarginL, MarginR, MarginV, Effect, Text
Comment: 0,0:00:00.01,0:00:00.02,Style,,0,0,0,,skip
Dialogue: 0,0:00:02.03,0:01:01.01,Style,,0,0,0,,{\i1}A,B\N{\i0}中
Dialogue: 0,0:00:02.04,0:01:01.02,Style,,0,0,0,,{\p1}m 0 0 l 1 1{\p0}
Dialogue: 0,0:00:01.01,0:00:02.01,Style,,0,0,0,,{\p2}m 0 0 l 4 4{\p0}声\h音
''';
  SubtitleLibrary local() => SubtitleLibrary(
    body: (_, {cancelToken}) => fail('not remote'),
    bytes: (_) => fail('not remote'),
  );
  test(
    'a browser import has no filesystem path and preserves the original bytes',
    () async {
      final library = local();
      final asset = await library.memory(srt, 'test.Srt');
      expect(asset.uri, 'memory://$vtt');
      final track = Subtitle(id: null, lan: '');
      library.remember(track, asset);
      expect(await library.export(track, .srt), srt);
      expect(utf8.decode((await library.export(track, .vtt))!), vtt);
      final json = (await library.export(track, .json))!;
      final next = await library.memory(json, 'data.BCC');
      expect(next.uri, 'memory://$vtt');
      expect(await next.export(.json), json);
    },
  );

  test(
    'on native players an SRT keeps its path and exports real WebVTT',
    () async {
      final dir = await Directory.systemTemp.createTemp('subtitle-save-');
      addTearDown(() => dir.delete(recursive: true));
      final file = await File(dir.uri.resolve('raw').toFilePath())
          .writeAsBytes(srt);
      final asset = await local().local(file.path, 'Dialog.en.srt');
      expect(asset.uri, file.path);
      expect(utf8.decode((await asset.export(.vtt))!), vtt);
      expect(await asset.export(.srt), srt);
    },
  );

  test('ASS dialogue is ordered by timestamp, keeps internal commas and removes drawings', () {
    final bytes = SubtitleFiles.convert((
      name: 'dialog.ass',
      bytes: utf8.encode(ass),
      format: SubtitleFormat.vtt,
    ));
    expect(
      utf8.decode(bytes),
      'WEBVTT\n\n00:00:01.010 --> 00:00:02.010\n声\u00a0音\n\n00:00:02.030 --> 00:01:01.010\nA,B\n中',
    );
  });

  test('WebVTT cue identifiers, comments and settings are not included as dialogue', () async {
    const source =
        'WEBVTT\n\nNOTE comment\n00:01.000 --> 00:02.000\nhidden\n\ncue #1\n00:20.001 --> 00:24.201 align:start\ntext\n';
    final asset = await local().memory(utf8.encode(source), 'clip.vtt');
    expect(
      utf8.decode((await asset.export(.srt))!),
      '1\n00:00:20,001 --> 00:00:24,201\ntext',
    );
    expect(await asset.export(.vtt), utf8.encode(source));
  });

  test('invalid text and encoding are absent from reported errors', () {
    for (final data in [
      utf8.encode('private'),
      Uint8List.fromList([0xff, ...utf8.encode('private')]),
    ]) {
      expect(
        () => SubtitleFiles.convert((
          name: 'x.ass',
          bytes: data,
          format: SubtitleFormat.json,
        )),
        throwsA(
          isA<FormatException>().having(
            (e) => e.toString(),
            'description',
            isNot(contains('private')),
          ),
        ),
      );
    }
  });
}
