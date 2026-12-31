import 'dart:async';

import 'package:flutter_smart_dialog/flutter_smart_dialog.dart';
import 'package:material_ui/material_ui.dart';

import 'package:pilinarafuture/domain/loading_state.dart';
import 'package:pilinarafuture/features/search/domain/filter.dart';
import 'package:pilinarafuture/http/search.dart';
import 'package:pilinarafuture/i18n/strings.dart';
import 'package:pilinarafuture/models/common/search/article_search_type.dart';
import 'package:pilinarafuture/models/common/search/search_type.dart';
import 'package:pilinarafuture/models/common/search/user_search_type.dart';
import 'package:pilinarafuture/models/common/search/video_search_type.dart';
import 'package:pilinarafuture/models/search/result.dart';
import 'package:pilinarafuture/observability/performance.dart';
import 'package:pilinarafuture/pages/search_result/controller.dart';
import 'package:pilinarafuture/pages/setting/widgets/list_editor_dialog.dart';
import 'package:pilinarafuture/presentation/page_model.dart';
import 'package:pilinarafuture/state/signals.dart';
import 'package:pilinarafuture/utils/extension/scroll_controller_ext.dart';

class SearchPanelController<R extends SearchNumData<T>, T>
    extends ListPageModel<R, T> {
  SearchPanelController({
    required this.session,
    required this.searchType,
  });
  final SearchResultController session;
  String get keyword => session.keyword;
  final SearchType searchType;
  SearchType get searchType_ => searchType;

  @override
  bool get hasFooter => true;

  // sort
  // common
  String order = '';

  // video
  VideoDurationType? videoDurationType; // int duration
  VideoZoneType? videoZoneType; // int? tids;
  int? pubBegin;
  int? pubEnd;

  // user
  Signal<UserOrderType>? userOrderType;
  Signal<UserType>? userType;

  // article
  Signal<ArticleZoneType>? articleZoneType; // int? categoryId;

  // client-side keyword filter
  final ListSignal<String> includeKeywords = ListSignal(<String>[]);
  final ListSignal<String> excludeKeywords = ListSignal(<String>[]);

  bool get supportsVideoTagFilter =>
      searchType == SearchType.all || searchType == SearchType.video;

  late final _filter = computed(
    () => SearchFilter(includeKeywords.value, excludeKeywords.value),
  );

  List<E> filterKeywords<E>(
    List<E> list,
    String? Function(E) getTitle, {
    Iterable<String>? Function(E)? getTags,
  }) {
    final filter = _filter.value;
    if (filter.empty || list.isEmpty) return list;
    return appPerformance.measureSync(
      Operation.searchFilter,
      () => filter.filter(list, getTitle, getTags: getTags),
    );
  }

  Widget buildKeywordFilterSection(
    BuildContext context,
    ThemeData theme,
    void Function(VoidCallback fn) setState,
  ) {
    final hasInc = includeKeywords.isNotEmpty;
    final hasExc = excludeKeywords.isNotEmpty;
    final hasAny = hasInc || hasExc;
    final primary = theme.colorScheme.primary;
    final error = theme.colorScheme.error;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 20),
        Text(
          tr('pages.search_panel.controller.text_f42867f2'),
          style: const TextStyle(fontSize: 16),
        ),
        const SizedBox(height: 6),
        Text(
          tr('pages.search_panel.controller.text_8c33a82c', [
            supportsVideoTagFilter
                ? tr('pages.search_panel.controller.argument_a447c385')
                : '',
          ]),
          style: TextStyle(
            fontSize: 12,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 10),
        if (hasAny) ...[
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (hasInc)
                ...includeKeywords.asMap().entries.map(
                  (e) => InputChip(
                    avatar: Text(
                      '+',
                      style: TextStyle(
                        color: primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    label: Text(e.value),
                    labelStyle: TextStyle(
                      fontSize: 13,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                    backgroundColor: theme.colorScheme.secondaryContainer,
                    deleteIconColor: theme.colorScheme.onSecondaryContainer,
                    onDeleted: () {
                      includeKeywords.removeAt(e.key);
                      setState(() {});
                    },
                  ),
                ),
              if (hasExc)
                ...excludeKeywords.asMap().entries.map(
                  (e) => InputChip(
                    avatar: Text(
                      '-',
                      style: TextStyle(
                        color: error,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    label: Text(e.value),
                    labelStyle: TextStyle(
                      fontSize: 13,
                      color: theme.colorScheme.onErrorContainer,
                    ),
                    backgroundColor: theme.colorScheme.errorContainer,
                    deleteIconColor: theme.colorScheme.onErrorContainer,
                    onDeleted: () {
                      excludeKeywords.removeAt(e.key);
                      setState(() {});
                    },
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _editKeywords(
                  context,
                  setState,
                  title: tr('pages.search_panel.controller.title_26f33d5c'),
                  keywords: includeKeywords,
                  theme: theme,
                  isInclude: true,
                ),
                icon: Icon(hasInc ? Icons.edit : Icons.add, size: 16),
                label: Text(
                  hasInc
                      ? tr('pages.search_panel.controller.text_48b22366')
                      : tr('pages.search_panel.controller.text_b8b82edd'),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _editKeywords(
                  context,
                  setState,
                  title: tr('pages.search_panel.controller.title_4b75b363'),
                  keywords: excludeKeywords,
                  theme: theme,
                  isInclude: false,
                ),
                icon: Icon(hasExc ? Icons.edit : Icons.remove, size: 16),
                label: Text(
                  hasExc
                      ? tr('pages.search_panel.controller.text_81981324')
                      : tr('pages.search_panel.controller.text_3b1aff14'),
                ),
              ),
            ),
          ],
        ),
        if (hasAny)
          TextButton(
            onPressed: () {
              includeKeywords.clear();
              excludeKeywords.clear();
              setState(() {});
            },
            child: Text(tr('pages.search_panel.controller.text_29ba2993')),
          ),
      ],
    );
  }

  Future<void> _editKeywords(
    BuildContext context,
    void Function(VoidCallback fn) setState, {
    required String title,
    required ListSignal<String> keywords,
    required ThemeData theme,
    required bool isInclude,
  }) async {
    final result = await showDialog<List<String>>(
      context: context,
      builder: (context) => ListEditorDialog(
        title: title,
        initialItems: List.from(keywords),
        hintText: supportsVideoTagFilter
            ? tr('pages.search_panel.controller.hinttext_18874498')
            : tr('pages.search_panel.controller.hinttext_1d288988'),
        itemLabel: isInclude
            ? tr('pages.search_panel.controller.itemlabel_0ce17fc2')
            : tr('pages.search_panel.controller.itemlabel_584a4dca'),
        validator: (value) {
          if (value.isEmpty) {
            return tr('pages.search_panel.controller.validator_8225dee9');
          }
          if (value.startsWith('#')) {
            if (!supportsVideoTagFilter) {
              return tr('pages.search_panel.controller.validator_ef8eea16');
            }
            return value.substring(1).trim().isEmpty
                ? tr('pages.search_panel.controller.validator_46970c82')
                : null;
          }
          try {
            RegExp(value);
            return null;
          } catch (_) {
            return tr('pages.search_panel.controller.validator_4c888103');
          }
        },
      ),
    );
    if (!disposed && context.mounted && result != null) {
      keywords.value = result;
      setState(() {});
      SmartDialog.showToast(
        tr('pages.search_panel.controller.showtoast_45c09649', [title]),
      );
    }
  }

  void onSortSearch({String? label}) {
    if (disposed) return;
    if (label != null) {
      SmartDialog.showToast(
        tr('pages.search_panel.controller.showtoast_97aaea86', [label]),
      );
    }
    onReload();
  }

  StreamSubscription<int>? _listener;

  @override
  void initialize() {
    super.initialize();
    _listener = session.reselected.listen((index) {
      if (!disposed && index == searchType.index) scrollController.animToTop();
    });
    queryData();
  }

  @override
  List<T>? getDataList(R response) {
    return response.list;
  }

  @override
  bool customHandleResponse(bool isRefresh, Success<R> response) {
    if (isRefresh) {
      session.publishCount(searchType, response.response.numResults ?? 0);
    }
    return false;
  }

  @override
  Future<LoadingState<R>> customGetData() => SearchHttp.searchByType<R>(
    searchType: searchType_,
    keyword: keyword,
    page: page,
    order: order,
    duration: videoDurationType?.index,
    tids: videoZoneType?.tids,
    orderSort: userOrderType?.value.orderSort,
    userType: userType?.value.index,
    categoryId: articleZoneType?.value.categoryId,
    pubBegin: pubBegin,
    pubEnd: pubEnd,
    cancelToken: pageRead.token,
  );

  @override
  Future<void> onReload() {
    scrollController.jumpToTop();
    return super.onReload();
  }

  Future<void> loadMoreManually() => super.onLoadMore();

  int _lastLoadMoreTime = 0;

  bool get hasKeywordFilter =>
      includeKeywords.isNotEmpty || excludeKeywords.isNotEmpty;

  @override
  Future<void> onLoadMore() async {
    if (hasKeywordFilter) {
      final now = DateTime.now().millisecondsSinceEpoch;
      if (now - _lastLoadMoreTime < 1200) return;
      await super.onLoadMore();
      _lastLoadMoreTime = DateTime.now().millisecondsSinceEpoch;
    } else {
      return super.onLoadMore();
    }
  }

  @override
  void release() {
    _listener?.cancel();
    super.release();
  }
}
