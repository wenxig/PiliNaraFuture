import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/search/presentation/session.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/pages/search_panel/controller.dart';

void main() {
  test(
    'search all applies the same filters to video and four auxiliary lanes',
    () {
      final session = SearchResultController('test')..start();
      addTearDown(session.dispose);
      final panel =
          SearchPanelController<SearchVideoData, SearchVideoItemModel>(
            session: session,
            searchType: .all,
          );
      panel.includeKeywords.addAll([r'music \d+', '纪录|电影', '#C++', '#Dart']);
      panel.excludeKeywords.addAll(['promo', '直播', '#ad', '#游戏']);
      final videos = List.generate(
        120,
        (i) => (
          title: ['音乐', 'music $i', '纪录片', '歌单', '直播', 'PROMO', '电影'][i % 7],
          tags: [i % 11 == 0 ? 'ad' : 'dev', i.isEven ? 'Dart' : 'C++', '音乐'],
        ),
      );
      final extras = videos.take(6).toList();
      final rounds = <int>[];
      var matches = 0;
      for (var round = 0; round < 9; ++round) {
        final clock = Stopwatch()..start();
        for (var build = 0; build < 500; ++build) {
          matches += panel
              .filterKeywords(
                videos,
                (row) => row.title,
                getTags: (row) => row.tags,
              )
              .length;
          for (var group = 0; group < 4; ++group) {
            matches += panel.filterKeywords(extras, (row) => row.title).length;
          }
        }
        rounds.add(clock.elapsedMicroseconds);
      }
      expect(matches, 391500);
      // ignore: avoid_print
      print('FILTER $matches $rounds');
    },
  );
}
