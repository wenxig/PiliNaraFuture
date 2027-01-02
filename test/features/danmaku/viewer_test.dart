import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/danmaku/application/viewer.dart';
import 'package:pilinarafuture/grpc/bilibili/community/service/dm/v1.pb.dart';

void main() {
  test(
    'different viewers never change cached identities or protobuf payloads',
    () {
      final source = [
        DanmakuElem(
          idStr: '9007199254740993',
          midHash: 'me',
          content: 'same',
          count: 3,
          progress: 1000,
        ),
        DanmakuElem(
          idStr: '9007199254740994',
          midHash: 'stranger',
          content: 'same',
          progress: 1000,
        ),
        DanmakuElem(
          idStr: '9007199254740995',
          midHash: 'other',
          isSelf: true,
          progress: 1000,
        ),
      ];
      final original = [for (final item in source) item.writeToBuffer()];
      final view = viewerDanmaku(source, 'me');
      expect(view.map((e) => e.isSelf), [true, false, false]);
      expect(view.first.count, 3);
      expect(view.map((e) => e.idStr), source.map((e) => e.idStr));
      expect(view[1], same(source[1]));
      expect(view[0], isNot(same(source[0])));
      expect(view[2], isNot(same(source[2])));
      expect(viewerDanmaku(source, 'other'), same(source));
      expect(viewerDanmaku(source, null), same(source));
      expect([for (final item in source) item.writeToBuffer()], original);
    },
  );
}
