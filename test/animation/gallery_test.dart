import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/gallery_viewer.dart';

void main() {
  test('rebound takeover and directional dismissal', () {
    final resumed = galleryDragOffset(const Offset(.5, -1), .18 / 2, 1000);
    expect(resumed + const Offset(0, -1), const Offset(45, -91));
    for (final sign in [-1.0, 1.0]) {
      expect(shouldDismissGallery(.1, 110 * sign, sign), isFalse);
      expect(shouldDismissGallery(.1, 120 * sign, sign), isTrue);
      expect(shouldDismissGallery(.1, -120 * sign, sign), isFalse);
      expect(shouldDismissGallery(.21, 0, sign), isTrue);
      expect(shouldDismissGallery(0, 120 * sign, sign), isFalse);
    }
  });
}
