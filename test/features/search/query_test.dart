import 'package:flutter_test/flutter_test.dart';

import 'package:pilinarafuture/features/search/data/query.dart';
import 'package:pilinarafuture/features/search/domain/query.dart';
import 'package:pilinarafuture/models/common/search/search_type.dart';

void main() {
  test(
    'unfiltered mixed search and later video pages retain the old wire shape',
    () {
      const base = {
        'keyword': 'A&B',
        'page_size': 20,
        'platform': 'pc',
        'web_location': 1430654,
      };
      expect(const SearchQuery(.all, 'A&B', 1).parameters(), {
        ...base,
        'search_type': 'all',
        'page': 1,
      });
      for (final page in [1, 2]) {
        final query = SearchQuery(
          .all,
          'A&B',
          page,
          options: const VideoOptions(),
        );
        expect(query.parameters(), {
          ...base,
          'search_type': page == 1 ? 'all' : 'video',
          'page': page,
          'duration': 0,
        });
      }
    },
  );

  test('only the selected category contributes options to the request', () {
    Map<String, Object> fields(SearchQuery query) =>
        query.parameters()..removeWhere(
          (key, _) => const {
            'keyword',
            'page',
            'page_size',
            'platform',
            'web_location',
          }.contains(key),
        );
    expect(
      fields(
        const SearchQuery(
          .all,
          'test',
          1,
          options: VideoOptions(
            order: .click,
            duration: .halfHour,
            zone: .game,
          ),
        ),
      ),
      {'search_type': 'video', 'order': 'click', 'duration': 2, 'tids': 4},
    );
    expect(
      fields(
        const SearchQuery(
          .bili_user,
          'test',
          1,
          options: CreatorOptions(.fansAsc, .verified),
        ),
      ),
      {
        'search_type': 'bili_user',
        'order': 'fans',
        'order_sort': 1,
        'user_type': 3,
      },
    );
    expect(
      fields(
        const SearchQuery(
          .article,
          'test',
          1,
          options: ArticleOptions(.pubdate, .game),
        ),
      ),
      {'search_type': 'article', 'order': 'pubdate', 'category_id': 1},
    );
    expect(
      fields(
        const SearchQuery(
          .article,
          'test',
          1,
          options: ArticleOptions(null, .all),
        ),
      ),
      {'search_type': 'article', 'category_id': 0},
    );
    expect(
      const SearchQuery(.live_room, 'x', 2).category,
      SearchType.live_room,
    );
  });

  test(
    'publication presets are inclusive local dates across month boundaries',
    () {
      final now = DateTime(2024, 3, 2, 12);
      expect(PublicationRange.preset(.all, now), isNull);
      expect(PublicationRange.preset(.day, now)!.first, DateTime(2024, 3, 2));
      expect(
        PublicationRange.preset(.halfYear, now)!.first,
        DateTime(2024, 3, 2 - 179),
      );
      final range = PublicationRange.preset(.week, now)!;
      final query = SearchQuery(
        .all,
        'test',
        1,
        options: VideoOptions(publication: range),
      );
      expect(query.category, SearchType.video);
      final fields = query.parameters();
      expect(
        fields['pubtime_begin_s'],
        DateTime(2024, 2, 25).millisecondsSinceEpoch ~/ 1000,
      );
      expect(
        fields['pubtime_end_s'],
        DateTime(2024, 3, 2, 23, 59, 59).millisecondsSinceEpoch ~/ 1000,
      );
      expect(() => PublicationRange(now, DateTime(2023)), throwsArgumentError);
    },
  );
}
