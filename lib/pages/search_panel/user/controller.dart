import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/design/route_result.dart';
import 'package:pilinarafuture/features/search/domain/query.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/search/user_search_type.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/pages/search/widgets/search_text.dart';
import 'package:pilinarafuture/pages/search_panel/controller.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/recommend_filter.dart';

class SearchUserController
    extends SearchPanelController<SearchUserData, SearchUserItemModel> {
  SearchUserController({
    required super.session,
    required super.searchType,
  });

  final userType = signal(UserType.all);
  final userOrderType = signal(UserOrderType.def);
  @override
  CreatorOptions get options =>
      CreatorOptions(userOrderType.peek(), userType.peek());

  @override
  List<SearchUserItemModel>? getDataList(SearchUserData response) => response
      .list
      ?.where(
        (item) =>
            !RecommendFilter.searchShouldRemove(item.mid, item.uname ?? ''),
      )
      .toList();

  void onShowFilterDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      constraints: BoxConstraints(
        maxWidth: min(640, MediaQuery.sizeOf(context).shortestSide),
      ),
      builder: (context) {
        final theme = Theme.of(context);
        return SingleChildScrollView(
          padding: EdgeInsets.only(
            top: 20,
            left: 16,
            right: 16,
            bottom: 100 + MediaQuery.viewPaddingOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 10),
              Text(
                tr('pages.search_panel.user.controller.text_008281ce'),
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: UserOrderType.values.map((e) {
                  final isCurr = e == userOrderType.value;
                  return SearchText(
                    text: e.label,
                    onTap: (_) {
                      userOrderType.value = e;
                      if (finishRoute(context)) onSortSearch(label: e.label);
                    },
                    bgColor: isCurr
                        ? theme.colorScheme.secondaryContainer
                        : null,
                    textColor: isCurr
                        ? theme.colorScheme.onSecondaryContainer
                        : null,
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),
              Text(
                tr('pages.search_panel.user.controller.text_82fa1455'),
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: UserType.values.map((e) {
                  final isCurr = e == userType.value;
                  return SearchText(
                    text: e.label,
                    onTap: (_) {
                      userType.value = e;
                      if (finishRoute(context)) onSortSearch(label: e.label);
                    },
                    bgColor: isCurr
                        ? theme.colorScheme.secondaryContainer
                        : null,
                    textColor: isCurr
                        ? theme.colorScheme.onSecondaryContainer
                        : null,
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }
}
