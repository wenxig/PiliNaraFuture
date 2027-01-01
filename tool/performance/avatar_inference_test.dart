import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:anti_deepseek/anti_deepseek.dart';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart' show debugPrintSynchronously;
import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/replies/domain/review_policy.dart';
import 'package:pilinarafuture/observability/report.dart';

import '../../test/support/review_models.dart';

// Only this exact public CC0 sample is accepted. Keep both the archive and
// the temporary decoded files outside the app's asset bundle.
List<File> _publicSample(String path) {
  final source = File(path);
  expect(source.lengthSync(), 10678897);
  final bytes = source.readAsBytesSync();
  expect(
    sha256.convert(bytes).toString(),
    '6152659cf3c3e12aa5b20594169dce0828975aa49541fe7f2b483fd0a7cb3ed9',
  );
  final dir = Directory.systemTemp.createTempSync('avatar-profile-');
  addTearDown(() => dir.delete(recursive: true));
  final images = <File>[];
  for (final entry in ZipDecoder().decodeBytes(bytes)) {
    if (!entry.isFile ||
        !(entry.name.endsWith('.webp') || entry.name.endsWith('.gif'))) {
      continue;
    }
    final extension = entry.name.split('.').last;
    images.add(
      File('${dir.path}/${images.length}.$extension')
        ..writeAsBytesSync(entry.content),
    );
  }
  expect(images, hasLength(64));
  return images;
}

void _measure(LocalDetector detector, String group, List<File> files) {
  final elapsed = <int>[];
  var matched = 0;
  var margin = .5;
  for (final file in files) {
    final watch = Stopwatch()..start();
    final prediction = detector.predict(file.absolute.path);
    elapsed.add(watch.elapsedMicroseconds);
    final score = prediction['present'] as double;
    expect(score, inInclusiveRange(0, 1));
    expect(prediction['absent'], closeTo(1 - score, 1e-10));
    expect(prediction['containsCharacter'], score >= .5);
    margin = math.min(margin, (score - .5).abs());
    if (score >= .5) matched++;
  }
  expect(elapsed, isNotEmpty);
  // A positive on a project icon is a potential false positive. Never require
  // a future classifier to reproduce it in order to pass.
  final result = {
    'group': group,
    'positive': matched,
    'minMargin': margin,
    'durationUs': Distribution(elapsed),
  };
  debugPrintSynchronously('PNF_AVATARS ${jsonEncode(result)}');
}

void main() {
  test(
    'check the published encoder and classifier on local reference pictures',
    () async {
      final model = await releaseFixture(ReviewStage.image);
      final detector = LocalDetector(
        .image,
        model.graph,
        sidecar: model.sidecar,
      );
      addTearDown(detector.close);
      if (Platform.environment['PILI_AVATAR_SAMPLE_ZIP'] case final path?) {
        _measure(detector, 'fanArt', _publicSample(path));
      }
      final icons =
          Directory('assets')
              .listSync(recursive: true, followLinks: false)
              .whereType<File>()
              .where((f) => f.path.endsWith('.png'))
              .toList()
            ..sort((a, b) => a.path.compareTo(b.path));
      _measure(detector, 'uiIcons', icons);
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}
