import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/utils/font_utils.dart';

void main() {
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
