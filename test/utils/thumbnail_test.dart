import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

import 'package:pilinarafuture/settings/settings.dart';
import 'package:pilinarafuture/settings/thumbnail.dart';
import 'package:pilinarafuture/storage/boxes.dart';

void main() {
  setUpAll(() async {
    localBoxes.setting = await Hive.openBox('setting', bytes: Uint8List(0));
    await prefs.write(K.defaultPicQa.to(63));
  });
  tearDownAll(Hive.close);
  test(
    'the original URL, transform, format and user quality floor are preserved',
    () {
      for (final (source, expected) in const [
        (null, ''),
        ('https://i/a.jpg', 'https://i/a.jpg@63q.webp'),
        ('//i/a.png', 'https://i/a.png@63q.webp'),
        ('HTTP://i/a.png@10w', 'https://i/a.png@10w_63q.webp'),
        ('http://i/a.png@10w_30h.webp', 'https://i/a.png@10w_30h_63q.webp'),
        ('//i/a@40w_1c.avif', 'https://i/a@40w_1c_63q.avif'),
        ('https://i/@name/a.gif', 'https://i/@name/a.gif@63q.webp'),
        (
          'https://i/a.jpg@12w_2c.WEBP?x=3',
          'https://i/a.jpg@12w_2c_63q.WEBP?x=3',
        ),
      ]) {
        expect(thumbnailUrl(source), expected);
      }
      expect(thumbnailUrl('//i/a.jpg', 100), 'https://i/a.jpg');
      expect(thumbnailUrl('//i/a.jpg', 90), 'https://i/a.jpg@90q.webp');
      expect(safeThumbnailUrl(null), '');
      expect(safeThumbnailUrl('//i/a.png?x=1'), 'https://i/a.png?x=1');
      expect(safeThumbnailUrl('//i/a.svg'), 'https://i/a.svg');
      expect(safeThumbnailUrl('//i/a.JPEG'), 'https://i/a.JPEG@63q.webp');
    },
  );
  test('preference changes affect the next request without invalidating a static cache', () async {
    await prefs.write(K.defaultPicQa.to(90));
    expect(thumbnailUrl('//i/a.jpg', 20), 'https://i/a.jpg@90q.webp');
  });
}
