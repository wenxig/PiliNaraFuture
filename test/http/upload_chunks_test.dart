import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:pilinarafuture/http/upload_chunks.dart';

void main() {
  Stream<Uint8List> blocks(List<List<int>> input) =>
      Stream.fromIterable(input.map(Uint8List.fromList));

  test('浏览器文件流按服务端分片大小拼接并保留最后一片', () async {
    final result = uploadChunks(
      blocks([
        [],
        [1, 2],
        [3, 4, 5, 6, 7],
        [8, 9, 10],
      ]),
      size: 10,
      chunkSize: 4,
    );
    expect(await result.toList(), [
      [1, 2, 3, 4],
      [5, 6, 7, 8],
      [9, 10],
    ]);
  });

  test('文件被截断或变大时不能完成投稿', () async {
    for (final size in [2, 4]) {
      final result = uploadChunks(
        blocks([
          [1, 2, 3],
        ]),
        size: size,
        chunkSize: 2,
      );
      await expectLater(result.toList(), throwsFormatException);
    }
  });
}
