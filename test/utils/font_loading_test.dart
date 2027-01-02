import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:hive_ce/hive.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/storage/boxes.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/utils/font_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('fonts', bytes: Uint8List(0));
    localBoxes.localCache = await Hive.openBox('cache', bytes: Uint8List(0));
  });
  tearDownAll(Hive.close);
  test(
    'the original caller completes once a real custom font is registered',
    () async {
      const family = 'privateImportedFamily';
      final file = File('assets/fonts/digital_id_num.ttf');
      final fonts = FontUtils.customFonts;
      appPerformance.start();
      try {
        fonts[family] = '${file.absolute.path}.absent';
        await FontUtils.loadFontIfNecessary(family);
        fonts[family] = file.absolute.path;
        final loaded = FontUtils.loadFontIfNecessary(family);
        expect(FontUtils.loadFontIfNecessary(family), same(loaded));
        await loaded!.timeout(const Duration(seconds: 2));
        expect(FontUtils.loadFontIfNecessary(family), isNull);
      } finally {
        fonts.remove(family);
        await appPerformance.stop();
      }
      final report = appPerformance.report!;
      expect(
        report.spans
            .where((s) => s.operation == Operation.fontLoad)
            .map((s) => s.outcome),
        [Outcome.failed, Outcome.success],
      );
      final output = jsonEncode(report);
      expect(output, isNot(contains(family)));
      expect(output, isNot(contains(file.path)));
    },
  );
  test(
    'missing fonts finish and release the pending entry for another attempt',
    () async {
      final first = FontUtils.loadFontIfNecessary('missing_for_test');
      expect(first, isNotNull);
      expect(FontUtils.loadFontIfNecessary('missing_for_test'), same(first));
      await first!.timeout(const Duration(milliseconds: 500));
      final next = FontUtils.loadFontIfNecessary('missing_for_test');
      expect(next, isNot(same(first)));
      await next!.timeout(const Duration(milliseconds: 500));
    },
  );
}
