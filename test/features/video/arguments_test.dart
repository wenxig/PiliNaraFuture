import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/video/application/arguments.dart';
import 'package:pilinarafuture/models/common/video/source_type.dart';

void main() {
  test('a session consumes explicit zero once without editing the route', () {
    const route = {'progress': 0, 'dirPath': '/first'};
    final source = VideoArguments.session(route);
    expect(source.hasProgress, isTrue);
    expect(source.takeProgress(), 0);
    expect(source.hasProgress, isFalse);
    expect(source.takeProgress(), isNull);
    source.directory = '/second';
    expect(source.directory, '/second');
    expect(route['dirPath'], '/first');
    expect(VideoArguments.session(route).takeProgress(), 0);
  });

  test(
    'PiP matching accepts legacy textual IDs but still distinguishes episodes',
    () {
      const fields = {'bvid': 'BVexample', 'epId': 7, 'seasonId': 5};
      final active = VideoArguments({...fields, 'cid': 14});
      expect(
        VideoArguments({...fields, 'cid': '14'}).identity,
        active.identity,
      );
      expect(
        VideoArguments({...fields, 'cid': 14, 'epId': 8}).identity,
        isNot(active.identity),
      );
      expect(VideoArguments(const {}).identity, isNull);
    },
  );

  test('queue-specific values retain their types and explicit choices', () {
    final defaults = VideoArguments({'sourceType': SourceType.watchLater});
    expect(defaults.savedForLater, isTrue);
    expect(defaults.mediaType, SourceType.watchLater.mediaType);
    final queue = VideoArguments({
      'sourceType': SourceType.watchLater,
      'viewLater': false,
      'mediaId': '123',
      'sortField': 2,
      'count': 8,
      'desc': true,
      'isContinuePlaying': true,
      'oid': 54,
    });
    expect(queue.savedForLater, isFalse);
    expect(queue.mediaId, '123');
    expect(queue.sort, 2);
    expect(queue.count, 8);
    expect(queue.descending, isTrue);
    expect(queue.continuePlaying, isTrue);
    expect(queue.anchor, 54);
  });
}
