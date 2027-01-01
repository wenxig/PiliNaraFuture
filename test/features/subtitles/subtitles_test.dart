import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/domain/subtitles.dart';
import 'package:pilinarafuture/features/subtitles/application/library.dart';
import 'package:pilinarafuture/features/subtitles/application/transcript.dart';
import 'package:pilinarafuture/models_new/video/video_play_info/subtitle.dart';

void main() {
  const cues = [
    {'from': 59.9998, 'to': 3599.9998, 'content': '  a\nb '},
    {'from': 3601.003, 'to': 3661, 'content': 'c'},
  ];
  final bytes = utf8.encode(jsonEncode({'body': cues}));

  test('round across minutes and hours once, preserving embedded lines', () {
    expect(
      SubtitleCodec.webVtt(cues),
      'WEBVTT\n\n00:01:00.000 --> 01:00:00.000\na\nb\n\n01:00:01.003 --> 01:01:01.000\nc',
    );
    expect(
      SubtitleCodec.srt(cues),
      '1\n00:01:00,000 --> 01:00:00,000\na\nb\n\n2\n01:00:01,003 --> 01:01:01,000\nc',
    );
    expect(Transcript.forAnalysis(cues).text, '[00:00:59] a\nb\n[01:00:01] c');
    expect(SubtitleCodec.isJson('Test.BCC'), isTrue);
    expect(SubtitleCodec.isJson('2.subtitle'), isTrue);
    expect(SubtitleCodec.isJson('notjson'), isFalse);
    expect(SubtitleCodec.extensions.any((ext) => ext.startsWith('.')), isFalse);
  });

  test('malformed text is never included in a format exception', () {
    for (final value in [
      'private data',
      '{"body":[{"content":"private data"}]}',
    ]) {
      expect(
        () => SubtitleCodec.fromJson(utf8.encode(value)),
        throwsA(
          isA<FormatException>().having(
            (e) => e.toString(),
            'message',
            isNot(contains('private data')),
          ),
        ),
      );
    }
  });

  test(
    'share pending conversion, cancel on source change, never key by track ID',
    () async {
      final work = <Completer<List<Object?>?>>[];
      final tokens = <CancelToken?>[];
      final library = SubtitleLibrary(
        body: (url, {cancelToken}) {
          tokens.add(cancelToken);
          final pending = Completer<List<Object?>?>();
          work.add(pending);
          return pending.future;
        },
        bytes: (_) async => bytes,
      );
      Subtitle track() =>
          Subtitle(id: 1, lan: 'zh', subtitleUrl: '//example.invalid');
      final first = track();
      final pending = library.resolve(first);
      expect(library.resolve(first), same(pending));
      library.clear();
      expect(tokens.single!.isCancelled, isTrue);
      final second = track();
      final next = library.resolve(second);
      work.last.complete(cues);
      final asset = await next;
      expect(asset!.uri, 'memory://${SubtitleCodec.webVtt(cues)}');
      work.first.complete([]);
      expect(await pending, isNull);
      expect(await library.resolve(second), same(asset));
      expect(
        utf8.decode((await library.export(second, .vtt))!),
        SubtitleCodec.webVtt(cues),
      );
      expect(work, hasLength(2));
      expect(await library.export(second, .json), bytes);
    },
  );

  test(
    'local BCC and legacy files play or export without a network client',
    () async {
      final folder = await Directory.systemTemp.createTemp('subtitle');
      addTearDown(() => folder.delete(recursive: true));
      final file = await File('${folder.path}/sample.BCC').writeAsBytes(bytes);
      final library = SubtitleLibrary(
        body: (_, {cancelToken}) => throw StateError('unexpected network'),
        bytes: (_) => throw StateError('unexpected network'),
      );
      final track = Subtitle(id: null, lan: '');
      library.remember(track, await library.local(file.path, 'sample.BCC'));
      expect(await library.export(track, .json), bytes);
      expect(
        utf8.decode((await library.export(track, .srt))!),
        SubtitleCodec.srt(cues),
      );
      final offline = await File('${folder.path}/legacy.vtt')
          .writeAsString(SubtitleCodec.webVtt(cues));
      final legacy = Subtitle(id: 1, lan: 'zh');
      library.remember(legacy, SubtitleAsset.file(offline.path));
      expect((await library.resolve(legacy))!.uri, offline.path);
      expect(
        utf8.decode((await library.export(legacy, .vtt))!),
        SubtitleCodec.webVtt(cues),
      );
    },
  );
}
