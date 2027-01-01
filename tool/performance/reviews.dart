import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show debugPrintSynchronously;
import 'package:path_provider/path_provider.dart';

import 'package:pilinarafuture/features/replies/application/filter.dart';
import 'package:pilinarafuture/features/replies/data/model_store.dart';
import 'package:pilinarafuture/features/replies/domain/model_catalog.dart';
import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/observability/performance.dart';

/// Old releases always shipped the text/username models. For an equivalent
/// profile run, opt in to copying just the pinned graphs into the sandbox.
/// Without this flag the benchmark never reads application support files.
const withReviewModels = bool.fromEnvironment('BENCH_MODELS');
String get fixtureVersion =>
    withReviewModels ? bundledCatalog[ReviewStage.text]!.tag : 'absent';

Future<void> prepareReviewModels(Directory sandbox, {Directory? files}) async {
  final target = ModelStore(
    Directory.fromUri(sandbox.uri.resolve('anti-deepseek/')),
  );
  final installed = files == null
      ? ModelStore(
          Directory.fromUri(
            (await getApplicationSupportDirectory()).uri.resolve(
              'anti-deepseek/',
            ),
          ),
        )
      : null;
  for (final stage in [ReviewStage.text, ReviewStage.username]) {
    final pinned = bundledCatalog[stage]!;
    final model = installed?.locate(pinned);
    for (final blob in pinned.files) {
      final source = files == null
          ? File(blob == pinned.graph ? model!.graph : model!.sidecar!)
          : File.fromUri(files.uri.resolve(blob.asset.filename));
      await target.write(stage, blob, (part) async {
        await source.copy(part.path);
        if (!await ModelStore.verify(part, blob)) {
          throw StateError('Wrong test weight: ${blob.asset.filename}');
        }
      });
    }
    await target.activate(pinned);
  }
  final filter = ReplyFilter.instance;
  await filter.models.open();
  if (!filter.textEnabled || filter.models.installed(.username) == null) {
    throw StateError('Incompatible review fixtures');
  }
}

(String, String) reviewInput(int i) {
  const names = ['鲸鱼', '普通用户', '旅途中的大肥鱼', '你是风儿'];
  const texts = [
    '画面很好看。',
    '具体来说，这个问题没有标准答案。关键是找到适合自己的方式。',
    '第一段好像是上期拍的？',
    '今天也来看视频了。',
  ];
  return (
    names[i % names.length],
    '${texts[(i ~/ names.length) % texts.length]} $i',
  );
}

/// Exercise the ordinary sender-first path, including the native worker and
/// isolate handoff. No avatars, remote lookups or real comment data.
Future<void> profileReviewBatches() async {
  final filter = ReplyFilter.instance;
  var id = 100000;
  for (final (pass, width) in [1, 1, 20, 20, 1, 1, 20].indexed) {
    final size = pass == 0 ? 1 : 80;
    final samples = List.generate(size, (i) {
      final (name, text) = reviewInput(i);
      return ReplySample(
        '${++id}',
        '9876',
        '${1000 + i}',
        name,
        '',
        text,
        const [],
        ctime: 1798761600,
      );
    });
    final before = ProcessInfo.currentRss;
    appPerformance
      ..scene = Scene.comments
      ..start();
    final elapsed = Stopwatch()..start();
    var filtered = 0;
    for (var start = 0; start < size; start += width) {
      final results = await Future.wait(
        samples.getRange(start, start + width).map(filter.evaluate),
      );
      for (final verdict in results) {
        if (verdict
            case {
              'origin': 'ai',
              'decisions': {
                'text': {'score': final num score},
                'username': {'label': String()},
              },
            }
            when score.isFinite) {
          if (verdict['filtered'] == true) filtered++;
        } else {
          throw StateError('Review incomplete');
        }
      }
    }
    elapsed.stop();
    await appPerformance.stop();
    final report = appPerformance.report!;
    if (report.omittedSpans != 0 ||
        report.operations[Operation.commentSender]?.duration.count != size ||
        report.operations[Operation.commentFilter]?.duration.count != size) {
      throw StateError('Missing inference samples');
    }
    final row = {
      'pass': pass,
      'model': filter.models.installed(.text)!.package.tag,
      'system': Platform.operatingSystem,
      'width': width,
      'samples': size,
      'filtered': filtered,
      'elapsedUs': elapsed.elapsedMicroseconds,
      'startRss': before,
      'endRss': ProcessInfo.currentRss,
      for (final entry in report.operations.entries)
        entry.key.name: entry.value.duration,
    };
    debugPrintSynchronously('PNF_REVIEWS ${jsonEncode(row)}');
    final out = Platform.environment['PNF_BENCH_OUTPUT'];
    if (out != null) {
      final dir = Directory('$out.traces')..createSync(recursive: true);
      File('${dir.path}/reviews-$pass.json')
          .writeAsStringSync(jsonEncode(report));
    }
    appPerformance.clear();
  }
}
