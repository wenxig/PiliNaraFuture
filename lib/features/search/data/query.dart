import 'package:pilinarafuture/features/search/domain/query.dart';

extension SearchFields on SearchQuery {
  Map<String, Object> parameters({String? gaiaVtoken}) => {
    'search_type': category.name,
    'keyword': keyword,
    'page': page,
    ...switch (options) {
      VideoOptions(
        :final order,
        :final duration,
        :final zone,
        :final publication,
      ) =>
        {
          if (order != .totalrank) 'order': order.name,
          'duration': duration.index,
          'tids': ?zone.tids,
          'pubtime_begin_s': ?publication?.from,
          'pubtime_end_s': ?publication?.through,
        },
      CreatorOptions(:final order, :final role) => {
        if (order.order.isNotEmpty) 'order': order.order,
        'order_sort': order.orderSort,
        'user_type': role.index,
      },
      ArticleOptions(:final order, :final zone) => {
        'order': ?order?.order,
        'category_id': zone.categoryId,
      },
      null => const <String, Object>{},
    },
    'page_size': 20,
    'platform': 'pc',
    'web_location': 1430654,
    'gaia_vtoken': ?gaiaVtoken,
  };
}
