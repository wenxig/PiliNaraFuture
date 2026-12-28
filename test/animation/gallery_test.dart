import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/common/widgets/image_viewer/gallery_viewer.dart';

void main() {
  test('gallery spring inherits release speed and settles at rest', () {
    for (final speed in [-.8, 0.0, .1]) {
      final spring = galleryRebound(.14, speed);
      expect(spring.x(0), .14);
      expect(spring.dx(0), closeTo(speed, .00001));
      expect(spring.x(.1), inExclusiveRange(0, .14));
      expect(spring.x(.4), 0);
    }
  });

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
