import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../../tool/performance/stage_video.dart';
import '../../tool/performance/video_corpus.dart';

void main() {
  late Directory root, source;
  late File config;
  const before = 'flutter:\n  assets:\n    - assets/catalog.json\n';

  setUp(() {
    root = Directory.systemTemp.createTempSync('video-stage-');
    source = Directory('${root.path}/fixtures')..createSync();
    Directory('${root.path}/assets').createSync();
    config = File('${root.path}/pubspec.yaml')..writeAsStringSync(before);
    for (final name in [
      'video.mp4',
      'segment-2.pb',
      'segment-1.pb',
      'account.pb',
      'segment-x.pb',
      'trace.json',
    ]) {
      File('${source.path}/$name').writeAsStringSync('fixture');
    }
  });

  tearDown(() => root.deleteSync(recursive: true));

  test('only stage a frozen corpus in a clean generated project', () async {
    await expectLater(stageVideo(root, source), throwsStateError);
    expect(config.readAsStringSync(), before);
    File('${root.path}/.generated').createSync();
    await stageVideo(root, source);
    final directory = Directory('${root.path}/$corpusAssets');
    expect(directory.listSync(), hasLength(3));
    expect(videoInputs(directory).map((f) => f.uri.pathSegments.last), [
      'segment-1.pb',
      'segment-2.pb',
      'video.mp4',
    ]);
    expect(
      config.readAsStringSync(),
      contains('    - assets/profile-video/\n'),
    );
    await expectLater(stageVideo(root, source), throwsStateError);
  });

  test('missing or empty media never changes generated assets', () async {
    File('${root.path}/.generated').createSync();
    final video = File('${source.path}/video.mp4')..writeAsBytesSync([]);
    await expectLater(stageVideo(root, source), throwsStateError);
    video.deleteSync();
    await expectLater(stageVideo(root, source), throwsStateError);
    expect(Directory('${root.path}/$corpusAssets').existsSync(), isFalse);
    expect(config.readAsStringSync(), before);
  });
}
