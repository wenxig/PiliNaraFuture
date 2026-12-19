import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/i18n/strings.dart';

void main() {
  test('Dart message keys resolve in the standalone Chinese catalog', () {
    final catalog =
        jsonDecode(File(chineseStringsAsset).readAsStringSync()) as Map;
    final directKey = RegExp(
      r"""\btr\s*\(\s*['"]([a-z0-9_.]+)['"]""",
      caseSensitive: false,
    );
    final missing = <String>{};
    var sites = 0;
    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) continue;
      for (final match in directKey.allMatches(entity.readAsStringSync())) {
        sites++;
        final key = match[1]!;
        if (!catalog.containsKey(key)) missing.add(key);
      }
    }
    expect(sites, greaterThan(0));
    expect(missing, isEmpty);
  });
}
